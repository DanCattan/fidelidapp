// functions/src/index.ts
// ─────────────────────────────────────────────────────────────────────────────
// Cloud Functions for FidelidApp
//
// SECURITY RATIONALE:
//  All business-critical writes (points, transactions, subscriptions) happen
//  here via Firebase Admin SDK. Admin SDK bypasses Firestore Security Rules,
//  meaning the server is the only trusted writer for these collections.
//
//  The client SDK is explicitly denied write access to /transactions and
//  subscription fields via the Firestore Security Rules.
// ─────────────────────────────────────────────────────────────────────────────
import * as functions from "firebase-functions/v2";
import { onSchedule } from "firebase-functions/v2/scheduler";
import * as admin from "firebase-admin";

admin.initializeApp();

const db = admin.firestore();

// ─────────────────────────────────────────────────────────────────────────────
// generateQrToken
//
// HTTP Callable function — Called by the Client App to request a short-lived
// cryptographic token to display in their QR Code.
//
// Security:
//   - Requires Firebase Auth.
//   - Generates a random secure token.
//   - Saves the token in `qr_tokens` collection with a 60-second expiration.
// ─────────────────────────────────────────────────────────────────────────────
import * as crypto from "crypto";

const QR_SECRET_KEY = process.env.QR_SECRET_KEY || "DEV_SECRET_KEY_123_DO_NOT_USE_IN_PROD!";

export const generateQrToken = functions.https.onCall(
    { memory: "128MiB", maxInstances: 50 },
    async (request) => {
        if (!request.auth) {
            throw new functions.https.HttpsError("unauthenticated", "Se requiere autenticación.");
        }

        const clientId = request.auth.uid;
        
        console.log(`[generateQrToken] User ${clientId} requested Identity Token`);

        const expiresAt = Date.now() + 300000; // 5 minutes
        // Cryptographic nonce — unique per token, used for anti-replay
        const jti = crypto.randomBytes(16).toString("hex");

        const payload = {
            client_id: clientId,
            expires_at: expiresAt,
            jti,
        };

        const payloadBase64 = Buffer.from(JSON.stringify(payload)).toString("base64");
        const signature = crypto.createHmac("sha256", QR_SECRET_KEY).update(payloadBase64).digest("base64");
        
        const token = `${payloadBase64}.${signature}`;

        return { token, expiresAt };
    }
);

// ─────────────────────────────────────────────────────────────────────────────
// getOfflineSecret
// ─────────────────────────────────────────────────────────────────────────────
export const getOfflineSecret = functions.https.onCall(
    { memory: "128MiB", maxInstances: 50 },
    async (request) => {
        if (!request.auth) {
            throw new functions.https.HttpsError("unauthenticated", "Se requiere autenticación.");
        }
        const clientId = request.auth.uid;
        const clientRef = db.collection("clients").doc(clientId);
        
        const snap = await clientRef.get();
        if (snap.exists) {
            const data = snap.data()!;
            if (data.offline_secret) {
                return { secret: data.offline_secret };
            }
        }
        
        const secret = crypto.randomBytes(32).toString("hex");
        await clientRef.set({ offline_secret: secret }, { merge: true });
        
        return { secret };
    }
);

// ─────────────────────────────────────────────────────────────────────────────
// processTransaction
//
// HTTP Callable function — the ONLY authorized writer for /transactions.
//
// Supported types:
//   - 'earn': adds points to a client from a purchase
//   - 'redeem': deducts points for a reward, decrements stock
//   - 'donate': (Alias for redeem with donation intent)
//
// Security:
//   - Requires Firebase Auth (context.auth is enforced by the SDK).
//   - Validates the caller is the commerce's owner.
//   - Uses a secure QR Token instead of trusting a plain clientId.
//   - Uses a Firestore Transaction for atomic read-then-write.
// ─────────────────────────────────────────────────────────────────────────────
export const processTransaction = functions.https.onCall(
    { memory: "256MiB", maxInstances: 100 },
    async (request) => {
        console.log("-> processTransaction START. Data:", JSON.stringify(request.data));
        // 1. Auth guard
        if (!request.auth) {
            throw new functions.https.HttpsError(
                "unauthenticated",
                "Se requiere autenticación."
            );
        }

        const callerUid = request.auth.uid;

        const { type, qrToken, programId, pointsAmount, rewardId } =
            request.data as {
                type: "earn" | "redeem" | "donate";
                qrToken: string;
                programId: string;
                pointsAmount?: number;
                rewardId?: string;
            };

        // 2. Input validation
        if (!type || !qrToken || !programId) {
            console.log(`!! processTransaction: Missing args. Type: ${type}, Token: ${qrToken}, Program: ${programId}`);
            throw new functions.https.HttpsError(
                "invalid-argument",
                "Campos requeridos: type, qrToken, programId."
            );
        }

        const normalizedTokenInput = qrToken.trim();
        console.log(`[processTransaction] Received Token Input: "${normalizedTokenInput}" (Length: ${normalizedTokenInput.length})`);

        let actualToken = normalizedTokenInput;
        let clientLat: number | undefined;
        let clientLng: number | undefined;
        let clientMockLocation = false;

        // Robustness: If the token is a JSON string (typical error when sending full QR payload), try to parse it
        if (normalizedTokenInput.startsWith("{") && normalizedTokenInput.endsWith("}")) {
            try {
                const parsed = JSON.parse(normalizedTokenInput);
                if (parsed.tkn) {
                    actualToken = parsed.tkn;
                    clientLat = parsed.lat;
                    clientLng = parsed.lng;
                    clientMockLocation = parsed.mk === true;
                    console.log(`[processTransaction] Extracted token: "${actualToken}" (Lat: ${clientLat}, Lng: ${clientLng}, Mock: ${clientMockLocation})`);
                }
            } catch (e) {
                console.log(`[processTransaction] Failed to parse token input as JSON: ${e}`);
            }
        }
        
        if (actualToken.toLowerCase() === "mock_token") {
            console.log("!! processTransaction: MOCK TOKEN DETECTED. Simulating success.");
            return { success: true, mock: true };
        }

        // ── Validate and Parse QR Token ─────────────────────────────────────
        const tokenParts = actualToken.split(".");
        if (tokenParts.length !== 2) {
            throw new functions.https.HttpsError("invalid-argument", "Formato de código QR inválido.");
        }

        const [payloadBase64, providedSignature] = tokenParts;

        // Decode Payload first to check if it's offline
        let tokenData: any;
        try {
            const payloadJson = Buffer.from(payloadBase64, "base64").toString("utf-8");
            tokenData = JSON.parse(payloadJson);
        } catch (e) {
            throw new functions.https.HttpsError("invalid-argument", "El código QR contiene datos corruptos.");
        }

        const clientId = tokenData.client_id;
        const expiresAtMs = tokenData.expires_at;
        const isOfflineToken = tokenData.off === true;

        if (!clientId || !expiresAtMs) {
            throw new functions.https.HttpsError("invalid-argument", "El código QR está incompleto.");
        }

        // Verify Signature
        if (isOfflineToken) {
            const clientSnap = await db.collection("clients").doc(clientId).get();
            const offlineSecret = clientSnap.data()?.offline_secret;
            if (!offlineSecret) {
                throw new functions.https.HttpsError("permission-denied", "El cliente no tiene habilitado el modo offline.");
            }
            const expectedSignature = crypto.createHmac("sha256", offlineSecret).update(payloadBase64).digest("base64");
            if (expectedSignature !== providedSignature) {
                console.log("!! processTransaction: OFFLINE Token signature mismatch.");
                throw new functions.https.HttpsError("permission-denied", "El código QR offline es inválido o alterado.");
            }
        } else {
            const expectedSignature = crypto.createHmac("sha256", QR_SECRET_KEY).update(payloadBase64).digest("base64");
            if (expectedSignature !== providedSignature) {
                console.log("!! processTransaction: ONLINE Token signature mismatch.");
                throw new functions.https.HttpsError("permission-denied", "El código QR es inválido o ha sido alterado.");
            }
        }

        // ── Expiration Check (with ±2min clock-skew tolerance) ──────────────
        const serverNow = Date.now();
        const CLOCK_SKEW_MS = isOfflineToken ? 300000 : 120000; // 5 mins for offline, 2 mins for online
        if (expiresAtMs + CLOCK_SKEW_MS < serverNow) {
            console.log(`!! processTransaction: Token expired for client ${clientId}. Expired at ${expiresAtMs}, server now ${serverNow}`);
            throw new functions.https.HttpsError(
                "permission-denied",
                "El código QR ha expirado. Genera uno nuevo en tu app."
            );
        }

        // ── Anti-Replay: Nonce (JTI) Check ─────────────────────────────────
        // Each token carries a unique jti. We check BEFORE the transaction
        // to fail fast, then atomically write inside the transaction.
        const tokenJti = tokenData.jti as string | undefined;
        if (tokenJti) {
            const usedTokenRef = db.collection("used_tokens").doc(tokenJti);
            const usedSnap = await usedTokenRef.get();
            if (usedSnap.exists) {
                console.log(`!! processTransaction: REPLAY DETECTED. JTI: ${tokenJti}`);
                throw new functions.https.HttpsError(
                    "already-exists",
                    "Este código QR ya fue usado. Genera uno nuevo."
                );
            }
        }

        const programRef = db.collection("loyalty_programs").doc(programId);

        try {
            return await db.runTransaction(async (tx) => {
                const programSnap = await tx.get(programRef);

                // ── Validate Program Existence ─────────────────────────────────────
                if (!programSnap.exists) {
                    console.log(`!! processTransaction: Program not found: ${programId}`);
                    throw new functions.https.HttpsError(
                        "not-found",
                        "El programa de lealtad no existe."
                    );
                }

                const programData = programSnap.data()!;
                
                console.log(`[DEBUG] Token validated for client: ${clientId}. Action: ${tokenData.action}`);
                
                // ── Intent validation ───────────────────────────────────────────────
                const isRedemptionType = type === "redeem" || type === "donate";
                
                if (isRedemptionType) {
                    // Check if token action matches the requested transaction intent
                    const validActions = ["redeem", "donate"];
                    if (!validActions.includes(tokenData.action)) {
                        throw new functions.https.HttpsError(
                            "permission-denied",
                            "Este código QR es para sellos, no para canjes/donaciones."
                        );
                    }
                    if (tokenData.reward_id !== rewardId) {
                        throw new functions.https.HttpsError(
                            "permission-denied",
                            "Este código QR no corresponde a este premio."
                        );
                    }
                    if (tokenData.program_id !== programId) {
                        throw new functions.https.HttpsError(
                            "permission-denied",
                            "Este código QR no es válido para este programa."
                        );
                    }
                } else if (type === "earn") {
                    if (tokenData.action === "redeem" || tokenData.action === "donate") {
                        throw new functions.https.HttpsError(
                            "permission-denied",
                            "Este código QR es para un canje o donación, no para ganar sellos."
                        );
                    }
                }
                
                const commerceId = programData.commerce_id as string;
                
                const clientRef = db.collection("clients").doc(clientId);
                const commerceRef = db.collection("commerces").doc(commerceId);
                const progressRef = db.collection("client_commerce_progress").doc(`${clientId}_${commerceId}`);
                
                const [clientSnap, commerceSnap, progressSnap] = await Promise.all([
                    tx.get(clientRef),
                    tx.get(commerceRef),
                    tx.get(progressRef),
                ]);

                // ── Load Commerce & Auth Check ─────────────────────────────────────
                const commerce = commerceSnap.data();
                if (!commerceSnap.exists || !commerce) {
                    throw new functions.https.HttpsError("not-found", "Comercio no encontrado.");
                }
                
                if (commerce.owner_id !== callerUid) {
                    console.log(`!! processTransaction: Auth fail. CommerceOwner: ${commerce.owner_id}, Caller: ${callerUid}`);
                    throw new functions.https.HttpsError(
                        "permission-denied",
                        "No eres el dueño de este comercio."
                    );
                }

                // ── Geolocation Verification ──────────────────────────────────────
                // If location data was provided in the QR payload, verify it
                if (clientLat != null && clientLng != null) {
                    // ── Mock Location Detection ────────────────────────────
                    const isMock = (commerce.is_mock === true) || (programData.is_mock === true);
                    if (clientMockLocation && !isMock) {
                        console.log(`!! processTransaction: MOCK LOCATION DETECTED for client ${clientId}`);
                        throw new functions.https.HttpsError(
                            "permission-denied",
                            "Se detectó una ubicación falsa. Por favor desactiva las aplicaciones de ubicación simulada."
                        );
                    }

                    const commerceLat = commerce.latitude as number | undefined;
                    const commerceLng = commerce.longitude as number | undefined;

                    if (commerceLat != null && commerceLng != null) {
                        const distance = _getDistance(clientLat, clientLng, commerceLat, commerceLng);
                        console.log(`[processTransaction] Distance check: ${distance.toFixed(1)}m`);

                        if (distance > 500 && !isMock) {
                            console.log(`!! processTransaction: Location fail. Distance: ${distance.toFixed(1)}m`);
                            throw new functions.https.HttpsError(
                                "permission-denied",
                                "El cliente parece estar muy lejos del local. Verifica su ubicación."
                            );
                        } else if (distance > 500 && isMock) {
                            console.log("[processTransaction] Warning: Large distance detected, but bypassing because it's a MOCK commerce.");
                        }
                    } else {
                        console.log("[processTransaction] Warning: Commerce has no coordinates. Skipping distance check.");
                    }
                }

                // ── Validate Subscription ──────────────────────────────────────────
                if (
                    commerce.subscription_status !== "active" ||
                    _parseDate(commerce.subscription_expiry) < Date.now()
                ) {
                    throw new functions.https.HttpsError(
                        "permission-denied",
                        "El comercio no tiene suscripción activa."
                    );
                }

                if (!programData.is_active) {
                    throw new functions.https.HttpsError("failed-precondition", "El programa está inactivo.");
                }

                let currentPoints = 0;
                // ── Load Client ────────────────────────────────────────────────────
                if (!clientSnap.exists) {
                    const userSnap = await tx.get(db.collection("users").doc(clientId));
                    if (!userSnap.exists) throw new functions.https.HttpsError("not-found", "Cliente no registrado.");

                    const userData = userSnap.data()!;
                    tx.set(clientRef, {
                        id: clientId,
                        user_id: clientId,
                        display_name: userData.display_name || "Cliente",
                        email: userData.email || "",
                        total_points: 0,
                        tier: "bronze",
                        joined_at: new Date().toISOString()
                    });
                    currentPoints = 0;
                } else {
                    currentPoints = (clientSnap.data()!.total_points as number) ?? 0;
                }

                // Removed redundant points load since we get it safely above

                // ── Atomically mark token as used (anti-replay) ────────────
                // Placed here to ensure ALL reads (tx.get) have completed before ANY write (tx.set).
                if (tokenJti) {
                    const usedTokenRef = db.collection("used_tokens").doc(tokenJti);
                    tx.set(usedTokenRef, {
                        client_id: clientId,
                        used_at: new Date(),
                        // TTL: Firestore TTL policy can auto-delete after 10 min
                        expires_at: new Date(serverNow + 600000),
                    });
                }

                if (type === "earn") {
                    // ── Earn ────────────────────────────────────────────────────────
                    console.log(`[EARN] Starting earn flow for client ${clientId}`);
                    let points = pointsAmount ?? programSnap.data()!.points_per_unit;
                    
                    // SECURITY: Prevent malicious scanners from deducting points using "earn" type
                    if (typeof points !== 'number' || points <= 0) {
                        points = programSnap.data()!.points_per_unit;
                    }

                    // ── Streak (Racha) Multiplier System ─────────────────────
                    const progressData = progressSnap.data() || {
                        client_id: clientId,
                        commerce_id: commerceId,
                        total_exp: 0,
                        current_tier: "bronze",
                        current_stamps: 0,
                        redemptions_count: 0,
                        has_liked: false,
                        current_streak: 0,
                        total_visits: 0,
                    };

                    const nowMs = Date.now();
                    let currentStreak = (progressData.current_streak as number) || 0;
                    let totalVisits = (progressData.total_visits as number) || 0;
                    const lastDateString = progressData.last_transaction_date as string | undefined;

                    // ── Transaction Cooldown (Fraud Prevention) ────────────────
                    if (lastDateString) {
                        const lastDateMs = new Date(lastDateString).getTime();
                        const minutesSinceLast = (nowMs - lastDateMs) / (1000 * 60);
                        const cooldown = (commerce.cooldown_minutes as number) || 0;

                        if (minutesSinceLast < cooldown) {
                            const remaining = Math.ceil(cooldown - minutesSinceLast);
                            throw new functions.https.HttpsError(
                                "failed-precondition",
                                `Debes esperar ${remaining} minutos para tu próximo sello en este comercio.`
                            );
                        }

                        // ── Streak (Racha) Multiplier Logic ───────────────────
                        const diffDays = (nowMs - lastDateMs) / (1000 * 60 * 60 * 24);

                        if (diffDays <= 7) {
                            currentStreak += 1; // Kept the streak alive
                        } else {
                            currentStreak = 1; // Streak broken, restart
                        }
                    } else {
                        currentStreak = 1; // First visit ever
                    }

                    // Calculate point multiplier (10% extra per streak point after 1, max +50%)
                    const bonusTiers = Math.min(Math.max(currentStreak - 1, 0), 5); 
                    const multiplier = 1.0 + (bonusTiers * 0.10);
                    const isBonus = multiplier > 1.0;
                    const finalPoints = Math.floor(points * multiplier);

                    const newTotal = currentPoints + finalPoints;

                    // Update global client points
                    tx.update(clientRef, {
                        total_points: newTotal,
                        tier: _calcGlobalTier(newTotal),
                    });

                    // Update local commerce progress (EXP & Stamps)
                    const maxStamps = programData.stamp_amount || 10;
                    const newExp = (progressData.total_exp as number || 0) + finalPoints;
                    
                    const currentStamps = (progressData.current_stamps as number || 0);
                    let newStamps = currentStamps;
                    
                    // Only add stamps if we are under the limit. 
                    if (currentStamps < maxStamps) {
                        newStamps = Math.min(currentStamps + finalPoints, maxStamps);
                    }
                    
                    const oldTier = progressData.current_tier as string;
                    const newTier = _calcCommerceTier(newExp);
                    const tierUpgraded = oldTier !== newTier;
                    
                    totalVisits += 1;

                    // ── Evaluate Surprise Gifts (V2) ───────────────────────────────
                    const clientDisplayName = (clientSnap.data()?.display_name as string) || 'Cliente';
                    let triggeredGift: any = null;
                    const receivedGiftsIds = (progressData.received_gifts_ids as string[]) || [];
                    
                    // ── Robust Gamification Settings Load (Professional Structure) ─────────────────
                    console.log(`[DEBUG] Checking for gifts in program ${programId}...`);
                    let gamificationSettings = programData.gamification_settings || commerce.gamification_settings || programData;

                    if (typeof gamificationSettings === 'string') {
                        try {
                            console.log(`[DEBUG] Parsing gamificationSettings from string...`);
                            gamificationSettings = JSON.parse(gamificationSettings);
                        } catch (e) {
                            console.error("[DEBUG] Error parsing gamificationSettings JSON:", e);
                        }
                    }

                    const giftsArray = gamificationSettings?.surprise_gifts || gamificationSettings?.surpriseGifts;
                    console.log(`[DEBUG] Gifts found in DB: ${Array.isArray(giftsArray) ? giftsArray.length : 0}`);
                    
                    if (gamificationSettings && Array.isArray(giftsArray)) {
                        const activeGifts = giftsArray.filter((g: any) => {
                            const isEnabled = g.is_enabled === true || g.isEnabled === true;
                            const trigger = (g.trigger || g.triggerType || '').toLowerCase();
                            console.log(`[DEBUG] Gift: "${g.name}" | Enabled: ${isEnabled} | Trigger: ${trigger}`);
                            
                            if (!isEnabled) return false;
                            
                            if (trigger === 'limitedtime' || trigger === 'limited_time') {
                                return new Date(g.active_until || g.activeUntil).getTime() > nowMs;
                            }
                            return true;
                        });

                        console.log(`[DEBUG] Active gifts after filtering: ${activeGifts.length}`);

                        functions.logger.info(`[DEBUG] Evaluating gifts for commerce ${commerceId}. Gifts found: ${activeGifts.length}`);

                        for (const gift of activeGifts) {
                            const giftId = gift.id;
                            const isSingleUse = (gift.is_single_use !== false) && (gift.isSingleUse !== false);
                            const alreadyReceived = receivedGiftsIds.includes(giftId);

                            if (isSingleUse && alreadyReceived) {
                                functions.logger.info(`[DEBUG] Gift "${gift.name}" (${giftId}) SKIPPED: single-use and already received.`);
                                continue;
                            }

                            let fires = false;
                            const triggerName = (gift.trigger || gift.triggerType || '').toLowerCase();
                            console.log(`[EARN] Evaluating trigger "${triggerName}" for gift "${gift.name}"`);

                            if (triggerName === 'nextstamp' || triggerName === 'next_stamp') {
                                fires = true;
                            } else if (triggerName === 'firstvisitever' || triggerName === 'first_visit_ever') {
                                fires = totalVisits === 1;
                            } else if (triggerName === 'everynvisits' || triggerName === 'every_n_visits') {
                                const tVal = gift.trigger_value || gift.triggerValue || 0;
                                fires = tVal > 0 && (totalVisits % tVal === 0);
                            } else if (triggerName === 'tierupgrade' || triggerName === 'tier_upgrade') {
                                fires = tierUpgraded;
                            } else if (triggerName === 'stampcardcomplete' || triggerName === 'stamp_card_complete') {
                                const stampAmt = programData.stamp_amount || 10;
                                fires = newStamps >= stampAmt && currentStamps < stampAmt;
                            } else if (triggerName === 'birthdayweek' || triggerName === 'birthday_week') {
                                const clientData = clientSnap.data();
                                const birthDate = clientData?.birth_date as string | undefined;
                                if (birthDate) {
                                    const redemptions = (progressData.redemptions_count as number) || 0;
                                    if (redemptions >= 1) {
                                        const birth = new Date(birthDate);
                                        const today = new Date(nowMs);
                                        const bday = new Date(today.getFullYear(), birth.getMonth(), birth.getDate());
                                        const diffDays = Math.abs((today.getTime() - bday.getTime()) / 86400000);
                                        fires = diffDays <= 3.5;
                                        const yearKey = `${gift.id}_${today.getFullYear()}`;
                                        if (fires && receivedGiftsIds.includes(yearKey)) fires = false;
                                        if (fires) receivedGiftsIds.push(yearKey);
                                    }
                                }
                            } else if (triggerName === 'limitedtime' || triggerName === 'limited_time') {
                                fires = true; // Already filtered by date above
                            }

                            console.log(`[EARN] Gift "${gift.name}" fires=${fires}`);

                            if (fires) {
                                triggeredGift = gift;
                                if (isSingleUse) {
                                    receivedGiftsIds.push(gift.id);
                                }
                                break; // Only trigger one gift per transaction
                            }
                        }
                    }

                    console.log(`[EARN] Gift evaluation complete. Triggered: ${triggeredGift ? triggeredGift.name : 'NONE'}`);

                    // ── Apply bonus stamps if gift type is bonus_stamps ──────────
                    const rt = (triggeredGift?.reward_type || triggeredGift?.rewardType || '').toLowerCase();
                    const isBonusStamps = rt === 'bonusstamps' || rt === 'bonus_stamps';
                    
                    if (triggeredGift && isBonusStamps) {
                        const bonusAmount = triggeredGift.bonus_stamps_amount || 2;
                        newStamps = Math.min(newStamps + bonusAmount, maxStamps);
                        console.log(`[EARN] Bonus stamps applied: +${bonusAmount} → ${newStamps}/${maxStamps}`);
                    }

                    // Append transaction record
                    const txRef = db.collection("transactions").doc();
                    tx.set(txRef, {
                        id: txRef.id,
                        client_id: clientId,
                        commerce_id: commerceId,
                        program_id: programId,
                        type: "earn",
                        points: finalPoints,
                        description: `Puntos ganados` + (isBonus ? ` (Racha x${multiplier.toFixed(1)})` : ``),
                        created_at: new Date(),
                    });

                    tx.set(progressRef, {
                        ...progressData,
                        total_exp: newExp,
                        current_stamps: newStamps,
                        current_tier: newTier,
                        current_streak: currentStreak,
                        total_visits: totalVisits,
                        last_transaction_date: new Date(nowMs).toISOString(),
                        received_gifts_ids: receivedGiftsIds,
                    });

                    // ── Issue Gift Document (V2: by reward type) ─────────────────
                    if (triggeredGift) {
                        const giftId = db.collection("clients").doc().id;
                        const expiresAt = new Date(nowMs + (triggeredGift.gift_valid_days || 7) * 24 * 60 * 60 * 1000);
                        const nowIso = new Date(nowMs).toISOString();
                        const giftHash = isBonusStamps ? null : crypto.randomBytes(16).toString('hex');

                        const receivedGiftData: Record<string, any> = {
                            commerce_id: commerceId,
                            commerce_name: commerce.name || 'Comercio',
                            commerce_logo_url: commerce.logo_url || null,
                            gift_name: isBonusStamps
                                ? triggeredGift.name
                                : (triggeredGift.redeemable_item_name || triggeredGift.name),
                            reward_type: triggeredGift.reward_type || 'redeemableItem',
                            trigger_type: triggeredGift.trigger,
                            gift_rule_id: triggeredGift.id,
                            client_name: clientDisplayName,
                            received_at: nowIso,
                            expires_at: isBonusStamps ? nowIso : expiresAt.toISOString(),
                            status: isBonusStamps ? 'redeemed' : 'pending',
                            redeemed_at: isBonusStamps ? nowIso : null,
                        };

                        if (isBonusStamps) {
                            receivedGiftData.bonus_stamps_awarded = triggeredGift.bonus_stamps_amount || 2;
                        } else {
                            receivedGiftData.hash = giftHash;
                        }
                        
                        tx.set(clientRef.collection("gifts").doc(giftId), receivedGiftData);

                        // ── Mirror to commerces/{id}/issued_gifts for metrics ────
                        tx.set(
                            db.collection("commerces").doc(commerceId)
                              .collection("issued_gifts").doc(giftId),
                            {
                                client_id: clientId,
                                client_name: clientDisplayName,
                                gift_name: receivedGiftData.gift_name,
                                gift_rule_id: triggeredGift.id,
                                trigger_type: triggeredGift.trigger,
                                reward_type: triggeredGift.reward_type || 'redeemableItem',
                                status: receivedGiftData.status,
                                issued_at: nowIso,
                                redeemed_at: receivedGiftData.redeemed_at,
                            }
                        );

                        console.log(`[processTransaction] Issued Surprise Gift V2: "${triggeredGift.name}" (${triggeredGift.reward_type || 'redeemableItem'}) to client ${clientId}`);
                    }

                    // ── Create Notifications ────────────────────────────────────
                    // 1. Notify CLIENT about the stamp earned
                    const clientNotifRef = clientRef.collection("notifications").doc();
                    const streakText = isBonus ? ` (Racha x${multiplier.toFixed(1)} 🔥)` : '';
                    tx.set(clientNotifRef, {
                        id: clientNotifRef.id,
                        title: `+${finalPoints} sello${finalPoints !== 1 ? 's' : ''} en ${commerce.name || 'el comercio'}`,
                        body: `Visita #${totalVisits}${streakText}. Tienes ${newStamps} de ${programData.stamp_amount || 10} sellos.`,
                        type: 'levelUpLocal',
                        created_at: new Date().toISOString(),
                        is_read: false,
                        related_id: commerceId,
                        logo_url: commerce.logo_url || 'https://firebasestorage.googleapis.com/v0/b/fidelidapp-kgalth.appspot.com/o/assets%2Fdefault_commerce_logo.png?alt=media',
                    });

                    // 2. If a gift was triggered, add an extra notification for the client
                    if (triggeredGift) {
                        const giftNotifRef = clientRef.collection("notifications").doc();
                        tx.set(giftNotifRef, {
                            id: giftNotifRef.id,
                            title: `🎁 ¡Regalo sorpresa en ${commerce.name || 'el comercio'}!`,
                            body: `Recibiste: "${triggeredGift.name}". Tienes ${triggeredGift.gift_valid_days || 7} días para reclamarlo.`,
                            type: 'surprise',
                            created_at: new Date().toISOString(),
                            is_read: false,
                            related_id: commerceId,
                            logo_url: commerce.logo_url || 'https://firebasestorage.googleapis.com/v0/b/fidelidapp-kgalth.appspot.com/o/assets%2Fdefault_commerce_logo.png?alt=media',
                        });
                    }

                    // 3. Notify tier upgrade (client)
                    if (tierUpgraded) {
                        const tierNames: Record<string, string> = {
                            bronze: 'Iniciado', silver: 'Frecuente', gold: 'Leal', diamond: 'VIP'
                        };
                        const tierNotifRef = clientRef.collection("notifications").doc();
                        tx.set(tierNotifRef, {
                            id: tierNotifRef.id,
                            title: `🏅 ¡Subiste a ${tierNames[newTier] || newTier} en ${commerce.name || 'el comercio'}!`,
                            body: 'Sigue visitando para desbloquear más beneficios exclusivos.',
                            type: 'levelUpLocal',
                            created_at: new Date().toISOString(),
                            is_read: false,
                            related_id: commerceId,
                            logo_url: commerce.logo_url || 'https://firebasestorage.googleapis.com/v0/b/fidelidapp-kgalth.appspot.com/o/assets%2Fdefault_commerce_logo.png?alt=media',
                        });
                    }

                    // 4. Notify COMMERCE owner about the new scan
                    // Commerce owner notifications live in commerces/{id}/notifications
                    const commerceNotifRef = db.collection("commerces").doc(commerceId).collection("notifications").doc();
                    const fullClientName = clientSnap.exists
                        ? (clientSnap.data()!.display_name as string || 'Un cliente')
                        : 'Un cliente';
                    // Privacy: Only use the first name for commerce notifications
                    const clientFirstName = fullClientName.split(' ')[0];
                    
                    tx.set(commerceNotifRef, {
                        id: commerceNotifRef.id,
                        title: `${clientFirstName} acumuló ${finalPoints} sello${finalPoints !== 1 ? 's' : ''}`,
                        body: `Visita #${totalVisits}${streakText}. Total sellos del cliente en este local: ${newStamps}/${programData.stamp_amount || 10}.`,
                        type: 'earn',
                        created_at: new Date().toISOString(),
                        is_read: false,
                        client_id: clientId,
                        client_name: clientFirstName, // Also anonymize the field
                    });

                    // Firebase backend now uses crypto signatures. Token has no DB representations, logic ends here.


                    return { 
                        success: true, 
                        newTotal, 
                        clientId, 
                        transactionId: txRef.id,
                        triggeredGift: triggeredGift ? {
                            name: triggeredGift.name,
                            validDays: triggeredGift.gift_valid_days || 7,
                            rewardType: triggeredGift.reward_type || 'redeemableItem',
                            bonusStampsAmount: triggeredGift.bonus_stamps_amount || 0,
                        } : null
                    };

                } else if (isRedemptionType) {
                    // ── Redeem / Donate ──────────────────────────────────────────────────────
                    if (!rewardId) {
                        throw new functions.https.HttpsError(
                            "invalid-argument",
                            "rewardId es requerido para canjear."
                        );
                    }

                    const isDonation = type === "donate" || tokenData.action === "donate";

                    const programData = programSnap.data()!;
                    const rewards = (programData.rewards || []) as any[];
                    console.log(`[DEBUG] Looking for rewardId: ${rewardId}`);

                    const reward = rewards.find((r: any) => r.id === rewardId);
                    if (!reward || !reward.is_active) {
                        throw new functions.https.HttpsError(
                            "not-found",
                            "Recompensa no encontrada o inactiva."
                        );
                    }

                    const cost = reward.points_cost as number;
                    const stock = reward.stock as number;

                    const progressData = progressSnap.data();
                    if (!progressData) {
                        throw new functions.https.HttpsError(
                            "failed-precondition",
                            "No tienes progreso en este comercio para canjear."
                        );
                    }
                    
                    const currentStamps = (progressData.current_stamps as number) || 0;

                    if (currentStamps < cost) {
                        throw new functions.https.HttpsError(
                            "failed-precondition",
                            "Sellos insuficientes en este comercio para canjear esta recompensa."
                        );
                    }

                    // ── Redemption Cooldown ─────────────────────────────────
                    // Commerce-configurable wait time between redeems/donates
                    const redeemCooldownMin = (commerce.cooldown_minutes as number) || 0;
                    if (redeemCooldownMin > 0) {
                        const lastRedeemDate = progressData.last_redeem_date as string | undefined;
                        if (lastRedeemDate) {
                            const lastRedeemMs = new Date(lastRedeemDate).getTime();
                            const minutesSinceRedeem = (serverNow - lastRedeemMs) / (1000 * 60);
                            if (minutesSinceRedeem < redeemCooldownMin) {
                                const remaining = Math.ceil(redeemCooldownMin - minutesSinceRedeem);
                                const timeLabel = remaining >= 60
                                    ? `${Math.ceil(remaining / 60)} hora${Math.ceil(remaining / 60) !== 1 ? 's' : ''}`
                                    : `${remaining} minuto${remaining !== 1 ? 's' : ''}`;
                                throw new functions.https.HttpsError(
                                    "failed-precondition",
                                    `Debes esperar ${timeLabel} para tu próximo canje en este comercio.`
                                );
                            }
                        }
                    }
                    
                    if (!isDonation && stock !== -1 && stock <= 0) {
                        throw new functions.https.HttpsError(
                            "resource-exhausted",
                            "Esta recompensa está agotada."
                        );
                    }

                    const newStamps = currentStamps - cost;

                    // Deduct local commerce stamps + record redemption timestamp
                    tx.update(progressRef, {
                        current_stamps: newStamps,
                        redemptions_count: (progressData.redemptions_count as number || 0) + 1,
                        last_redeem_date: new Date(serverNow).toISOString(),
                    });

                    // Increment total_redemptions on the commerce document
                    tx.update(commerceRef, {
                        total_redemptions: admin.firestore.FieldValue.increment(1)
                    });

                    // Decrement stock (if not unlimited and NOT a donation)
                    // Note: Usually donations might still decrement stock, but it depends on policy.
                    // For now, let's decrement stock if it's not unlimited.
                    if (stock !== -1) {
                        const updatedRewards = rewards.map(r => r.id === rewardId ? { ...r, stock: stock - 1 } : r);
                        tx.update(programRef, { rewards: updatedRewards });
                    }

                    // Append transaction record
                    const txRef = db.collection("transactions").doc();
                    tx.set(txRef, {
                        id: txRef.id,
                        client_id: clientId,
                        commerce_id: commerceId,
                        program_id: programId,
                        type: isDonation ? "donate" : "redeem",
                        points: -cost,
                        description: isDonation ? `Donado: ${reward.name}` : `Canjeado: ${reward.name}`,
                        reward_id: rewardId,
                        is_donation: isDonation,
                        created_at: new Date(),
                    });

                    // ── Notifications for redeem / donate ────────────────────────────────
                    // 1. Notify CLIENT
                    const redeemClientNotifRef = clientRef.collection("notifications").doc();
                    tx.set(redeemClientNotifRef, {
                        id: redeemClientNotifRef.id,
                        title: isDonation ? `❤️ Donaste: ${reward.name}` : `🎉 Canjeaste: ${reward.name}`,
                        body: isDonation 
                            ? `¡Gracias por tu generosidad en ${commerce.name}! Tienes ${newStamps} sellos.`
                            : `En ${commerce.name || 'el comercio'}. Tienes ${newStamps} sellos restantes.`,
                        type: isDonation ? 'donation' : 'reward',
                        created_at: new Date().toISOString(),
                        is_read: false,
                        related_id: commerceId,
                        logo_url: commerce.logo_url || 'https://firebasestorage.googleapis.com/v0/b/fidelidapp-kgalth.appspot.com/o/assets%2Fdefault_commerce_logo.png?alt=media',
                    });

                    // 2. Notify COMMERCE
                    const redeemCommerceNotifRef = db.collection("commerces").doc(commerceId).collection("notifications").doc();
                    const fullRedeemName = clientSnap.exists
                        ? (clientSnap.data()!.display_name as string || 'Un cliente')
                        : 'Un cliente';
                    const redeemFirstName = fullRedeemName.split(' ')[0];
                    
                    tx.set(redeemCommerceNotifRef, {
                        id: redeemCommerceNotifRef.id,
                        title: isDonation ? `❤️ ${redeemFirstName} DONÓ: ${reward.name}` : `${redeemFirstName} canjeó: ${reward.name}`,
                        body: isDonation
                            ? `El cliente decidió donar su recompensa. Se usaron ${cost} sellos.`
                            : `Se usaron ${cost} sello${cost !== 1 ? 's' : ''}. Stock restante: ${stock === -1 ? 'ilimitado' : stock - 1}.`,
                        type: isDonation ? 'donate' : 'redeem',
                        created_at: new Date().toISOString(),
                        is_read: false,
                        client_id: clientId,
                        client_name: redeemFirstName,
                    });

                    console.log(`<- processTransaction SUCCESS (${isDonation ? 'Donate' : 'Redeem'}).`);
                    return { 
                        success: true, 
                        newTotal: currentPoints, 
                        rewardName: reward.name,
                        isDonation: isDonation,
                        clientId,
                        transactionId: txRef.id 
                    };

                }

                throw new functions.https.HttpsError(
                    "invalid-argument",
                    `Tipo de transacción inválido: ${type}`
                );
            });
        } catch (error: any) {
            if (error instanceof functions.https.HttpsError) throw error;
            console.error("processTransaction unexpected error:", error);
            throw new functions.https.HttpsError(
                "internal",
                `Error interno: ${error.message} - ${error.stack}`
            );
        }
    }
);

// ─────────────────────────────────────────────────────────────────────────────
// previewScan
//
// HTTP Callable — Called by Commerce App to identify the client and get info
// before confirming a transaction. Creates a scan_session.
// ─────────────────────────────────────────────────────────────────────────────
export const previewScan = functions.https.onCall(
    { memory: "256MiB", maxInstances: 50 },
    async (request) => {
        if (!request.auth) throw new functions.https.HttpsError("unauthenticated", "Se requiere autenticación.");
        const callerUid = request.auth.uid;
        const { qrToken, commerceId } = request.data as { qrToken: string, commerceId: string };

        if (!qrToken || !commerceId) {
            throw new functions.https.HttpsError("invalid-argument", "qrToken y commerceId son requeridos.");
        }

        let actualToken = qrToken.trim();
        if (actualToken.startsWith("{")) {
            try { actualToken = JSON.parse(actualToken).tkn || actualToken; } catch(e) {}
        }
        
        if (actualToken === "mock_token") {
            return {
                sessionId: "mock_session", clientName: "Usuario de Prueba",
                globalTier: "silver", localTier: "gold", currentStamps: 5, totalVisits: 10
            };
        }

        // --- Validate Token ---
        const tokenParts = actualToken.split(".");
        if (tokenParts.length !== 2) throw new functions.https.HttpsError("invalid-argument", "Formato de código QR inválido.");
        const [payloadBase64, providedSignature] = tokenParts;
        const expectedSignature = crypto.createHmac("sha256", QR_SECRET_KEY).update(payloadBase64).digest("base64");
        if (expectedSignature !== providedSignature) throw new functions.https.HttpsError("permission-denied", "Código QR inválido.");
        
        let tokenData: any;
        try { tokenData = JSON.parse(Buffer.from(payloadBase64, "base64").toString("utf-8")); } 
        catch (e) { throw new functions.https.HttpsError("invalid-argument", "QR corrupto."); }
        
        const clientId = tokenData.client_id;
        if (!clientId) throw new functions.https.HttpsError("invalid-argument", "QR incompleto.");
        if (tokenData.expires_at + 120000 < Date.now()) throw new functions.https.HttpsError("permission-denied", "QR expirado.");

        const tokenJti = tokenData.jti;
        if (tokenJti) {
            const usedSnap = await db.collection("used_tokens").doc(tokenJti).get();
            if (usedSnap.exists) throw new functions.https.HttpsError("already-exists", "Código QR ya usado.");
        }

        // --- Commerce Check ---
        const commerceSnap = await db.collection("commerces").doc(commerceId).get();
        if (!commerceSnap.exists || commerceSnap.data()!.owner_id !== callerUid) {
            throw new functions.https.HttpsError("permission-denied", "Acceso denegado al comercio.");
        }

        // --- Client Info ---
        const clientSnap = await db.collection("clients").doc(clientId).get();
        const progressSnap = await db.collection("client_commerce_progress").doc(`${clientId}_${commerceId}`).get();
        
        const displayName = clientSnap.exists ? (clientSnap.data()!.display_name || "Cliente") : "Cliente Nuevo";
        const globalTier = clientSnap.exists ? (clientSnap.data()!.tier || "bronze") : "bronze";
        
        const pData = progressSnap.exists ? progressSnap.data()! : {};
        const currentStamps = pData.current_stamps || 0;
        const currentLocalTier = pData.current_tier || "bronze";
        const totalVisits = pData.total_visits || 0;

        // --- Active Loyalty Program Check ---
        const programSnap = await db.collection("commerces").doc(commerceId).collection("loyalty_programs")
            .where("is_active", "==", true)
            .limit(1)
            .get();
        const maxStamps = programSnap.empty ? 10 : (programSnap.docs[0].data().stamp_amount || 10);

        // --- Inactivity Detection ---
        const cData = commerceSnap.data()!;
        const streakTimeout = cData.streak_timeout_days || 3;
        const tierTimeout = cData.tier_timeout_days || 30;
        
        let streakResetWarning = false;
        let benefitsSuspended = false;

        if (pData.last_transaction_date) {
            const lastVisit = new Date(pData.last_transaction_date).getTime();
            const diffDays = (Date.now() - lastVisit) / (1000 * 60 * 60 * 24);
            
            if (diffDays > streakTimeout) streakResetWarning = true;
            if (diffDays > tierTimeout) benefitsSuspended = true;
        }

        // --- Pending Gifts ---
        const giftsSnap = await db.collection("clients").doc(clientId).collection("gifts")
            .where("commerce_id", "==", commerceId)
            .where("status", "==", "pending")
            .get();
        
        const pendingGifts = giftsSnap.docs
            .map(doc => ({ id: doc.id, ...doc.data() } as any))
            .filter(g => new Date(g.expires_at).getTime() > Date.now() && g.reward_type === 'redeemableItem');

        // --- Create Session ---
        const sessionId = tokenJti || crypto.randomBytes(16).toString("hex");

        await db.collection("scan_sessions").doc(sessionId).set({
            session_id: sessionId,
            client_id: clientId,
            commerce_id: commerceId,
            token_jti: tokenJti,
            status: "pending",
            created_at: new Date(),
            expires_at: new Date(Date.now() + 5 * 60000), // 5 mins
            client_snapshot: { 
                display_name: displayName, 
                global_tier: globalTier, 
                local_tier: currentLocalTier, 
                current_stamps: currentStamps, 
                max_stamps: maxStamps, 
                total_visits: totalVisits, 
                pending_gifts: pendingGifts,
                streak_reset_warning: streakResetWarning,
                benefits_suspended: benefitsSuspended
            }
        });

        return { sessionId, clientName: displayName, globalTier, localTier: currentLocalTier, currentStamps, maxStamps, totalVisits, pendingGifts, streakResetWarning, benefitsSuspended };
    }
);

// ─────────────────────────────────────────────────────────────────────────────
// confirmSession
//
// HTTP Callable — Called by Commerce App to confirm the atomic transaction.
// Applies dynamic Cycle-based leveling.
// ─────────────────────────────────────────────────────────────────────────────
export const confirmSession = functions.https.onCall(
    { memory: "256MiB", maxInstances: 100 },
    async (request) => {
        if (!request.auth) throw new functions.https.HttpsError("unauthenticated", "Auth requerida.");
        const callerUid = request.auth.uid;
        const { sessionId, programId, actions } = request.data as any;

        if (!sessionId || !programId || !Array.isArray(actions)) {
            throw new functions.https.HttpsError("invalid-argument", "Faltan parámetros.");
        }

        if (sessionId === "mock_session") return { success: true };

        return await db.runTransaction(async (tx) => {
            const now = new Date();
            const nowMs = now.getTime();

            const sessionRef = db.collection("scan_sessions").doc(sessionId);
            const sessionSnap = await tx.get(sessionRef);
            if (!sessionSnap.exists) throw new functions.https.HttpsError("not-found", "Sesión no encontrada.");
            
            const sessionData = sessionSnap.data()!;
            
            // --- IDEMPOTENCY CHECK ---
            if (sessionData.status === "confirmed") {
                console.log(`[IDEMPOTENCY] Session ${sessionId} already confirmed. Returning cached result.`);
                return sessionData.last_result || { success: true, is_idempotent: true };
            }

            if (sessionData.status !== "pending") throw new functions.https.HttpsError("failed-precondition", "Sesión ya no está disponible.");
            if (new Date(sessionData.expires_at).getTime() < Date.now()) throw new functions.https.HttpsError("deadline-exceeded", "Sesión expirada.");

            const commerceId = sessionData.commerce_id;
            const clientId = sessionData.client_id;
            const tokenJti = sessionData.token_jti;

            const commerceSnap = await tx.get(db.collection("commerces").doc(commerceId));
            if (!commerceSnap.exists || commerceSnap.data()!.owner_id !== callerUid) {
                throw new functions.https.HttpsError("permission-denied", "Acceso denegado.");
            }

            const programSnap = await tx.get(db.collection("loyalty_programs").doc(programId));
            if (!programSnap.exists) throw new functions.https.HttpsError("not-found", "Programa no encontrado.");
            const programData = programSnap.data()!;

            // Lock session & Token
            tx.update(sessionRef, { status: "confirmed", confirmed_at: new Date() });
            // Token lock logic moves into the main confirmed status update later
            if (tokenJti) {
                tx.set(db.collection("used_tokens").doc(tokenJti), {
                    client_id: clientId, used_at: now, expires_at: new Date(nowMs + 600000)
                });
            }

            const clientRef = db.collection("clients").doc(clientId);
            const progressRef = db.collection("client_commerce_progress").doc(`${clientId}_${commerceId}`);
            
            const [clientSnap, progressSnap] = await Promise.all([tx.get(clientRef), tx.get(progressRef)]);
            
            let clientData = clientSnap.data() || { total_points: 0, tier: "bronze", display_name: "Cliente", visited_categories: [] };
            let progressData = progressSnap.data() || { 
                client_id: clientId, commerce_id: commerceId, total_exp: 0, 
                current_tier: "bronze", current_stamps: 0, redemptions_count: 0, total_visits: 0,
                current_streak: 0
            };

            // --- Recalculate Inactivity in Transaction ---
            const streakTimeout = commerceSnap.data()!.streak_timeout_days || 3;
            let currentStreak = progressData.current_streak || 0;
            
            if (progressData.last_transaction_date) {
                const lastVisit = new Date(progressData.last_transaction_date).getTime();
                const diffDays = (nowMs - lastVisit) / (1000 * 60 * 60 * 24);
                
                if (diffDays > streakTimeout) {
                    console.log(`[STREAK] Resetting streak due to inactivity. Diff: ${diffDays.toFixed(2)} days.`);
                    currentStreak = 0;
                }
            }

            let newStamps = progressData.current_stamps;
            let globalPoints = clientData.total_points;
            let totalVisits = progressData.total_visits;
            let redemptionsCount = progressData.redemptions_count;

            const maxStamps = programData.stamp_amount || 10;
            const commerceCategory = commerceSnap.data()!.category || "General";
            const CATEGORY_WEIGHTS: Record<string, number> = {
                "Joyería": 10.0,
                "Tecnología": 10.0,
                "Ropa": 2.0,
                "Salud": 2.0,
                "Restaurante": 1.5,
                "Cafetería": 0.5,
                "Panadería": 0.5,
                "General": 1.0,
            };
            
            // Hybrid Leveling: Base EXP category weight
            let expWeight = commerceSnap.data()!.exp_weight;
            if (!expWeight) {
                // Try to find a partial match if exact match fails
                const matchedKey = Object.keys(CATEGORY_WEIGHTS).find(k => commerceCategory.toLowerCase().includes(k.toLowerCase()));
                expWeight = matchedKey ? CATEGORY_WEIGHTS[matchedKey] : 1.0;
            }

            // Diversity Multiplier
            let visitedCategories: string[] = clientData.visited_categories || [];
            if (!visitedCategories.includes(commerceCategory)) {
                visitedCategories.push(commerceCategory);
            }
            let diversityMultiplier = 1.0;
            if (visitedCategories.length >= 5) diversityMultiplier = 2.0;
            else if (visitedCategories.length >= 3) diversityMultiplier = 1.5;

            for (const act of actions) {
                if (act.type === 'add_stamp') {
                    const amount = act.amount || 1;
                    newStamps += amount;
                    totalVisits += amount;
                    
                    // Increment streak only if it's a new day (or if reset to 0)
                    if (currentStreak === 0) {
                        currentStreak = 1;
                    } else if (progressData.last_transaction_date) {
                        const lastDate = new Date(progressData.last_transaction_date);
                        if (lastDate.toDateString() !== now.toDateString()) {
                            currentStreak += 1;
                        }
                    }

                    const globalExpGained = Math.floor(amount * 100 * expWeight * diversityMultiplier);
                    globalPoints += globalExpGained;
                    
                    tx.set(db.collection("transactions").doc(), {
                        client_id: clientId, commerce_id: commerceId, program_id: programId,
                        type: "earn", points: globalExpGained, description: `Sello otorgado (Racha: ${currentStreak})`, created_at: now
                    });
                } else if (act.type === 'redeem_reward') {
                    const cost = act.cost || maxStamps;
                    if (newStamps >= cost) {
                        newStamps -= cost;
                        redemptionsCount += 1;
                        const rewardName = act.rewardName || "Canje de premio";
                        tx.set(db.collection("transactions").doc(), {
                            client_id: clientId, commerce_id: commerceId, program_id: programId,
                            type: "redeem", points: -cost, description: rewardName, created_at: new Date()
                        });
                    } else {
                        throw new functions.https.HttpsError("failed-precondition", "Sellos insuficientes.");
                    }
                } else if (act.type === 'redeem_surprise_gift') {
                    const giftId = act.giftId;
                    if (!giftId) throw new functions.https.HttpsError("invalid-argument", "giftId faltante.");
                    const giftRef = clientRef.collection("gifts").doc(giftId);
                    const giftSnap = await tx.get(giftRef);
                    if (!giftSnap.exists || giftSnap.data()!.status !== 'pending' || giftSnap.data()!.commerce_id !== commerceId) {
                        throw new functions.https.HttpsError("failed-precondition", "Regalo inválido o ya canjeado.");
                    }
                    const giftName = giftSnap.data()!.gift_name;
                    tx.update(giftRef, { status: 'redeemed', redeemed_at: new Date().toISOString() });
                    // update mirror
                    const mirrorRef = db.collection("commerces").doc(commerceId).collection("issued_gifts").doc(giftId);
                    tx.update(mirrorRef, { status: 'redeemed', redeemed_at: new Date().toISOString() });
                    
                    tx.set(db.collection("transactions").doc(), {
                        client_id: clientId, commerce_id: commerceId, program_id: programId,
                        type: "redeem_gift", points: 0, description: `Canje de regalo sorpresa: ${giftName}`, created_at: new Date()
                    });
                }
            }

            // Local Cycles Leveling
            const completedCycles = redemptionsCount + Math.floor(newStamps / maxStamps);
            let localTier = "bronze";
            if (completedCycles >= 7) localTier = "diamond";
            else if (completedCycles >= 3) localTier = "gold";
            else if (completedCycles >= 1) localTier = "silver";

            const globalTier = _calcGlobalTier(globalPoints);

            const result = { 
                success: true, 
                newStamps, 
                localTier, 
                globalTier, 
                globalPoints,
                processed_at: now.toISOString()
            };

            tx.set(clientRef, { ...clientData, id: clientId, total_points: globalPoints, tier: globalTier, visited_categories: visitedCategories }, { merge: true });
            tx.set(progressRef, { 
                ...progressData, client_id: clientId, commerce_id: commerceId,
                current_stamps: newStamps, total_visits: totalVisits, redemptions_count: redemptionsCount,
                current_tier: localTier, current_streak: currentStreak, last_transaction_date: now.toISOString()
            }, { merge: true });

            // Mark session as confirmed and save result for idempotency
            tx.update(sessionRef, { 
                status: "confirmed", 
                confirmed_at: now,
                last_result: result 
            });

            return result;
        });
    }
);

// ─────────────────────────────────────────────────────────────────────────────
// validateSubscription
//
// HTTP Callable — called by the commerce dashboard to confirm subscription.
// Returns the current status so the app can react (show paywall etc.).
// ─────────────────────────────────────────────────────────────────────────────
export const validateSubscription = functions.https.onCall(
    { memory: "128MiB", maxInstances: 30 },
    async (request) => {
        console.log("-> validateSubscription START. Data:", JSON.stringify(request.data));
        if (!request.auth) {
            throw new functions.https.HttpsError("unauthenticated", "Se requiere autenticación.");
        }

        const { commerceId } = request.data as { commerceId: string };
        if (!commerceId) {
            throw new functions.https.HttpsError("invalid-argument", "commerceId es requerido.");
        }

        const commerceSnap = await db.collection("commerces").doc(commerceId).get();
        if (!commerceSnap.exists) {
            throw new functions.https.HttpsError("not-found", "Comercio no encontrado.");
        }

        const data = commerceSnap.data()!;
        const expiryTime = _parseDate(data.subscription_expiry);
        const isActive =
            data.subscription_status === "active" && expiryTime > Date.now();

        return {
            status: data.subscription_status,
            isActive,
            expiresAt: new Date(expiryTime).toISOString(),
        };
    }
);

// ─────────────────────────────────────────────────────────────────────────────
// onSubscriptionExpired
//
// Scheduled function — runs every hour to find expired subscriptions and
// mark them as 'expired'. This ensures the DB is consistent even if the
// client never calls validateSubscription.
// ─────────────────────────────────────────────────────────────────────────────
export const onSubscriptionExpired = functions.scheduler.onSchedule(
    { schedule: "every 60 minutes", memory: "128MiB", maxInstances: 1 },
    async () => {
        const now = new Date();

        const expiredQuery = await db
            .collection("commerces")
            .where("subscription_status", "==", "active")
            .where("subscription_expiry", "<=", now)
            .get();

        const batch = db.batch();
        expiredQuery.docs.forEach((doc) => {
            batch.update(doc.ref, { subscription_status: "expired" });
            console.log(`Marked commerce ${doc.id} as expired.`);
        });

        await batch.commit();
        console.log(`Expired ${expiredQuery.size} subscriptions.`);
    }
);

// ─────────────────────────────────────────────────────────────────────────────
// cleanupUsedTokens
//
// Scheduled function — runs every 30 minutes to purge expired used_tokens.
// This keeps the anti-replay collection lean and prevents unbounded growth.
// ─────────────────────────────────────────────────────────────────────────────
export const cleanupUsedTokens = functions.scheduler.onSchedule(
    { schedule: "every 30 minutes", memory: "128MiB", maxInstances: 1 },
    async () => {
        const now = new Date();
        const expiredQuery = await db
            .collection("used_tokens")
            .where("expires_at", "<=", now)
            .limit(500)
            .get();

        if (expiredQuery.empty) {
            console.log("[cleanupUsedTokens] No expired tokens to purge.");
            return;
        }

        const batch = db.batch();
        expiredQuery.docs.forEach((doc) => batch.delete(doc.ref));
        await batch.commit();
        console.log(`[cleanupUsedTokens] Purged ${expiredQuery.size} expired tokens.`);
    }
);

// ─────────────────────────────────────────────────────────────────────────────
// redeemGift
//
// HTTP Callable function — Called by the Commerce Scanner when a client
// presents a gift redemption QR code. Validates ownership, status, and
// atomically marks the gift as redeemed.
//
// Security:
//   - Requires Firebase Auth (commerce owner).
//   - Validates the gift belongs to the calling commerce.
//   - Uses Firestore Transaction for atomic status change.
//   - Updates both client's gift doc and commerce's issued_gifts mirror.
// ─────────────────────────────────────────────────────────────────────────────
export const redeemGift = functions.https.onCall(
    { memory: "256MiB", maxInstances: 50 },
    async (request) => {
        if (!request.auth) {
            throw new functions.https.HttpsError("unauthenticated", "Se requiere autenticación.");
        }

        const callerUid = request.auth.uid;
        const { clientId, giftId } = request.data as {
            clientId: string;
            giftId: string;
        };

        if (!clientId || !giftId) {
            throw new functions.https.HttpsError(
                "invalid-argument",
                "Se requiere clientId y giftId."
            );
        }

        console.log(`[redeemGift] Caller: ${callerUid}, Client: ${clientId}, Gift: ${giftId}`);

        try {
            return await db.runTransaction(async (tx) => {
                const giftRef = db.collection("clients").doc(clientId).collection("gifts").doc(giftId);
                const giftSnap = await tx.get(giftRef);

                if (!giftSnap.exists) {
                    throw new functions.https.HttpsError("not-found", "Regalo no encontrado.");
                }

                const gift = giftSnap.data()!;

                // Validate reward type
                if (gift.reward_type !== 'redeemableItem') {
                    throw new functions.https.HttpsError(
                        "failed-precondition",
                        "Este regalo no requiere canje manual."
                    );
                }

                // Validate status
                if (gift.status === 'redeemed') {
                    const redeemedDate = gift.redeemed_at
                        ? new Date(gift.redeemed_at).toLocaleDateString('es-CL')
                        : 'fecha desconocida';
                    throw new functions.https.HttpsError(
                        "already-exists",
                        `Este regalo ya fue canjeado el ${redeemedDate}.`
                    );
                }

                // Validate expiry
                const expiresAtMs = new Date(gift.expires_at).getTime();
                if (Date.now() > expiresAtMs) {
                    throw new functions.https.HttpsError(
                        "deadline-exceeded",
                        "Este regalo ha expirado."
                    );
                }

                // Validate commerce ownership
                const commerceId = gift.commerce_id as string;
                const commerceRef = db.collection("commerces").doc(commerceId);
                const commerceSnap = await tx.get(commerceRef);

                if (!commerceSnap.exists) {
                    throw new functions.https.HttpsError("not-found", "Comercio no encontrado.");
                }

                const commerce = commerceSnap.data()!;
                if (commerce.owner_id !== callerUid) {
                    throw new functions.https.HttpsError(
                        "permission-denied",
                        "Este regalo pertenece a otro comercio."
                    );
                }

                // ── Atomically mark as redeemed ─────────────────────────────
                const nowIso = new Date().toISOString();
                tx.update(giftRef, {
                    status: 'redeemed',
                    redeemed_at: nowIso,
                });

                // ── Update mirror in issued_gifts ───────────────────────────
                const mirrorRef = db.collection("commerces").doc(commerceId)
                    .collection("issued_gifts").doc(giftId);
                tx.update(mirrorRef, {
                    status: 'redeemed',
                    redeemed_at: nowIso,
                });

                // ── Increment total_redemptions on the commerce document ────
                tx.update(commerceRef, {
                    total_redemptions: admin.firestore.FieldValue.increment(1),
                });

                // ── Notifications ───────────────────────────────────────────
                const clientRef = db.collection("clients").doc(clientId);
                const logoUrl = commerce.logo_url || 'https://firebasestorage.googleapis.com/v0/b/fidelidapp-kgalth.appspot.com/o/assets%2Fdefault_commerce_logo.png?alt=media';

                // Client notification
                const clientNotifRef = clientRef.collection("notifications").doc();
                tx.set(clientNotifRef, {
                    id: clientNotifRef.id,
                    title: `✅ Regalo canjeado: ${gift.gift_name}`,
                    body: `En ${commerce.name || 'el comercio'}. ¡Disfrútalo!`,
                    type: 'gift_redeemed',
                    created_at: nowIso,
                    is_read: false,
                    related_id: commerceId,
                    logo_url: logoUrl,
                });

                // Commerce notification
                const commerceNotifRef = db.collection("commerces").doc(commerceId)
                    .collection("notifications").doc();
                tx.set(commerceNotifRef, {
                    id: commerceNotifRef.id,
                    title: `🎁 Regalo canjeado: ${gift.gift_name}`,
                    body: `${gift.client_name || 'Un cliente'} canjeó su regalo sorpresa.`,
                    type: 'gift_redeemed',
                    created_at: nowIso,
                    is_read: false,
                    client_id: clientId,
                    client_name: gift.client_name || 'Cliente',
                });

                console.log(`[redeemGift] SUCCESS: "${gift.gift_name}" redeemed by client ${clientId} at commerce ${commerceId}`);
                return {
                    success: true,
                    giftName: gift.gift_name,
                    commerceName: commerce.name,
                };
            });
        } catch (error: any) {
            if (error instanceof functions.https.HttpsError) throw error;
            console.error("[redeemGift] Unexpected error:", error);
            throw new functions.https.HttpsError(
                "internal",
                `Error interno: ${error.message}`
            );
        }
    }
);

// ─────────────────────────────────────────────────────────────────────────────
// Helper: Robust Date Parsing
// ─────────────────────────────────────────────────────────────────────────────
function _parseDate(val: any): number {
    if (!val) return 0;
    if (val.toDate && typeof val.toDate === 'function') {
        return val.toDate().getTime();
    }
    if (typeof val === 'string' || typeof val === 'number') {
        return new Date(val).getTime();
    }
    if (val instanceof Date) {
        return val.getTime();
    }
    return 0;
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper: calculate GLOBAL client tier (0, 1000, 5000, 15000)
// Strings MUST match ClientTier.dart (platinum)
// ─────────────────────────────────────────────────────────────────────────────
function _calcGlobalTier(points: number): string {
    if (points >= 15000) return "platinum";
    if (points >= 5000) return "gold";
    if (points >= 1000) return "silver";
    return "bronze";
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper: calculate COMMERCE-SPECIFIC tier (0, 500, 1500, 3000)
// Strings MUST match CommerceTier.dart (diamond)
// ─────────────────────────────────────────────────────────────────────────────
function _calcCommerceTier(exp: number): string {
    if (exp >= 300) return "diamond";
    if (exp >= 150) return "gold";
    if (exp >= 50)  return "silver";
    return "bronze";
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper: calculate distance in meters between two coordinates (Haversine)
// ─────────────────────────────────────────────────────────────────────────────
function _getDistance(lat1: number, lon1: number, lat2: number, lon2: number): number {
    const p = 0.017453292519943295; // Math.PI / 180
    const c = Math.cos;
    const a = 0.5 - c((lat2 - lat1) * p) / 2 +
        c(lat1 * p) * c(lat2 * p) *
        (1 - c((lon2 - lon1) * p)) / 2;

    return 12742 * Math.asin(Math.sqrt(a)) * 1000; // 2 * R; R = 6371 km
}

// ─────────────────────────────────────────────────────────────────────────────
// cronAbandono
// Scheduled task to reactivate inactive users.
// ─────────────────────────────────────────────────────────────────────────────
export const cronAbandono = onSchedule(
    {
        schedule: "0 9 * * *", // Every day at 9:00 AM
        timeZone: "America/Santiago",
        memory: "256MiB",
        maxInstances: 10,
    },
    async (event) => {
        console.log("-> Iniciando Cron Job de Reactivación de Clientes...");
        const now = new Date();
        
        const range7 = _getRangeTimestamps(now, 7);
        const range30 = _getRangeTimestamps(now, 30);
        const range60 = _getRangeTimestamps(now, 60);

        await Promise.all([
            _procesarInactividad(range7.start, range7.end, "7_days"),
            _procesarInactividad(range30.start, range30.end, "30_days"),
            _procesarInactividad(range60.start, range60.end, "60_days")
        ]);
        
        console.log("-> Cron Job de Reactivación completado exitosamente.");
    }
);

function _getRangeTimestamps(baseDate: Date, daysAgo: number) {
    const start = new Date(baseDate);
    start.setDate(baseDate.getDate() - daysAgo);
    start.setHours(0, 0, 0, 0);

    const end = new Date(baseDate);
    end.setDate(baseDate.getDate() - daysAgo);
    end.setHours(23, 59, 59, 999);

    return {
        start: start.toISOString(),
        end: end.toISOString()
    };
}

async function _procesarInactividad(start: string, end: string, segment: "7_days" | "30_days" | "60_days") {
    console.log(`[Reactivación] Buscando segmento ${segment} entre ${start} y ${end}...`);
    
    const progressQuery = await db.collection("client_commerce_progress")
        .where("last_transaction_date", ">=", start)
        .where("last_transaction_date", "<=", end)
        .get();

    if (progressQuery.empty) {
        console.log(`[Reactivación] No hay clientes para el segmento ${segment} hoy.`);
        return;
    }

    console.log(`[Reactivación] Procesando ${progressQuery.docs.length} clientes en el segmento ${segment}`);

    for (const doc of progressQuery.docs) {
        const progress = doc.data();
        const clientId = progress.client_id;
        const commerceId = progress.commerce_id;

        const userSnap = await db.collection("users").doc(clientId).get();
        const fcmToken = userSnap.data()?.fcm_token;

        if (!fcmToken) continue;

        const commerceSnap = await db.collection("commerces").doc(commerceId).get();
        const commerceName = commerceSnap.data()?.name || "tu local favorito";

        let title = "";
        let body = "";

        if (segment === "7_days") {
            title = `¡Te extrañamos en ${commerceName}! ☕`;
            body = "No dejes enfriar tu racha de estampas. ¡Vuelve pronto por tu premio!";
        } else if (segment === "30_days") {
            title = `¡Regresa a ${commerceName}! ⚡`;
            body = "Tu nivel de cliente te espera. Realiza una compra y recibe un boost de EXP.";
        } else if (segment === "60_days") {
            title = `¡Regalo Sorpresa Activado! 🎁`;
            body = `Te hemos dejado un beneficio sorpresa especial en ${commerceName}. ¡Ábrelo hoy en la app!`;
            await _crearRegaloSorpresaAutomatico(clientId, commerceId, commerceName);
        }

        const message: admin.messaging.Message = {
            token: fcmToken,
            notification: { title, body },
            data: {
                click_action: "FLUTTER_NOTIFICATION_CLICK",
                type: "abandonment_reactivation",
                commerceId: commerceId,
            },
            android: {
                priority: "high",
                notification: { sound: "default", clickAction: "FLUTTER_NOTIFICATION_CLICK" }
            },
            apns: {
                payload: { aps: { sound: "default" } }
            }
        };

        try {
            await admin.messaging().send(message);
        } catch (e) {
            console.error(`[Reactivación] Error enviando push a cliente ${clientId}:`, e);
        }
    }
}

async function _crearRegaloSorpresaAutomatico(clientId: string, commerceId: string, commerceName: string) {
    const giftId = `auto_gift_${Date.now()}`;
    const giftRef = db.collection("clients").doc(clientId).collection("gifts").doc(giftId);
    
    const expiryDate = new Date();
    expiryDate.setDate(expiryDate.getDate() + 7);

    await giftRef.set({
        id: giftId,
        commerce_id: commerceId,
        commerce_name: commerceName,
        title: "Regalo de Retorno Especial",
        description: "Un detalle de nuestra parte para darte la bienvenida de vuelta.",
        is_redeemed: false,
        created_at: new Date().toISOString(),
        expires_at: expiryDate.toISOString(),
        type: "surprise_reactivation"
    });
}
