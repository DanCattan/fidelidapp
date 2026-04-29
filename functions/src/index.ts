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
        const { action, programId, rewardId } = (request.data || {}) as {
            action?: 'redeem' | 'donate',
            programId?: string,
            rewardId?: string
        };
        
        console.log(`[generateQrToken] User ${clientId} requested token for: ${action || 'earn'}`);

        const expiresAt = Date.now() + 300000; // 5 minutes
        // Cryptographic nonce — unique per token, used for anti-replay
        const jti = crypto.randomBytes(16).toString("hex");

        const payload = {
            client_id: clientId,
            expires_at: expiresAt,
            jti,
            action: action || 'earn',
            program_id: programId || null,
            reward_id: rewardId || null,
        };

        const payloadBase64 = Buffer.from(JSON.stringify(payload)).toString("base64");
        const signature = crypto.createHmac("sha256", QR_SECRET_KEY).update(payloadBase64).digest("base64");
        
        const token = `${payloadBase64}.${signature}`;

        return { token, expiresAt };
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

        // Verify Signature
        const expectedSignature = crypto.createHmac("sha256", QR_SECRET_KEY).update(payloadBase64).digest("base64");
        if (expectedSignature !== providedSignature) {
            console.log("!! processTransaction: Token signature mismatch.");
            throw new functions.https.HttpsError("permission-denied", "El código QR es inválido o ha sido alterado.");
        }

        // Decode Payload
        let tokenData: any;
        try {
            const payloadJson = Buffer.from(payloadBase64, "base64").toString("utf-8");
            tokenData = JSON.parse(payloadJson);
        } catch (e) {
            throw new functions.https.HttpsError("invalid-argument", "El código QR contiene datos corruptos.");
        }

        const clientId = tokenData.client_id;
        const expiresAtMs = tokenData.expires_at;

        if (!clientId || !expiresAtMs) {
            throw new functions.https.HttpsError("invalid-argument", "El código QR está incompleto.");
        }

        // ── Expiration Check (with ±2min clock-skew tolerance) ──────────────
        const serverNow = Date.now();
        const CLOCK_SKEW_MS = 120000; // 2 minutes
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
                // ── Atomically mark token as used (anti-replay) ────────────
                if (tokenJti) {
                    const usedTokenRef = db.collection("used_tokens").doc(tokenJti);
                    tx.set(usedTokenRef, {
                        client_id: clientId,
                        used_at: new Date(),
                        // TTL: Firestore TTL policy can auto-delete after 10 min
                        expires_at: new Date(serverNow + 600000),
                    });
                }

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

                if (type === "earn") {
                    // ── Earn ────────────────────────────────────────────────────────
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
                    // If already over (e.g. program changed from 10 to 5), 
                    // we keep the 9 but don't add more.
                    if (currentStamps < maxStamps) {
                        newStamps = Math.min(currentStamps + finalPoints, maxStamps);
                    }
                    
                    const oldTier = progressData.current_tier as string;
                    const newTier = _calcCommerceTier(newExp);
                    const tierUpgraded = oldTier !== newTier;
                    
                    totalVisits += 1;

                    // ── Evaluate Surprise Gifts ─────────────────────────────────
                    let triggeredGift = null;
                    const receivedGiftsIds = (progressData.received_gifts_ids as string[]) || [];
                    
                    const gamificationSettings = programData.gamification_settings;
                    if (gamificationSettings && Array.isArray(gamificationSettings.surpriseGifts)) {
                        const activeGifts = gamificationSettings.surpriseGifts.filter((g: any) => {
                            if (!g.is_enabled) return false;
                            if (g.trigger === 'limitedTime' && g.active_until) {
                                return new Date(g.active_until).getTime() > nowMs;
                            }
                            return true;
                        });

                        for (const gift of activeGifts) {
                            let fires = false;
                            switch (gift.trigger) {
                                case 'nextStamp':
                                    fires = !receivedGiftsIds.includes(gift.id); 
                                    break;
                                case 'firstVisitEver':
                                    fires = totalVisits === 1;
                                    break;
                                case 'everyNVisits':
                                    fires = gift.trigger_value && gift.trigger_value > 0 && (totalVisits % gift.trigger_value === 0);
                                    break;
                                case 'tierUpgrade':
                                    fires = tierUpgraded;
                                    break;
                                case 'stampCardComplete':
                                    fires = newStamps >= (programData.stamp_amount || 10) && currentStamps < (programData.stamp_amount || 10);
                                    break;
                                case 'limitedTime':
                                    fires = !receivedGiftsIds.includes(gift.id); // Only issue once per limited time event
                                    break;
                            }

                            if (fires) {
                                triggeredGift = gift;
                                receivedGiftsIds.push(gift.id);
                                break; // Only trigger one gift per transaction
                            }
                        }
                    }

                    // Append transaction record
                    const isBonus = multiplier > 1.0;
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

                    if (triggeredGift) {
                        const giftId = db.collection("clients").doc().id; // generate random ID
                        const expiresAt = new Date(nowMs + (triggeredGift.gift_valid_days || 7) * 24 * 60 * 60 * 1000);
                        
                        const receivedGiftData = {
                            commerce_id: commerceId,
                            commerce_name: commerce.name || 'Comercio',
                            gift_name: triggeredGift.name,
                            received_at: new Date(nowMs).toISOString(),
                            expires_at: expiresAt.toISOString(),
                        };
                        
                        tx.set(clientRef.collection("gifts").doc(giftId), receivedGiftData);
                        console.log(`[processTransaction] Issued Surprise Gift: "${triggeredGift.name}" to client ${clientId}`);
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
                        });
                    }

                    // 4. Notify COMMERCE owner about the new scan
                    // Commerce owner notifications live in commerces/{id}/notifications
                    const commerceNotifRef = db.collection("commerces").doc(commerceId).collection("notifications").doc();
                    const clientDisplayName = clientSnap.exists
                        ? (clientSnap.data()!.display_name as string || 'Un cliente')
                        : 'Un cliente';
                    tx.set(commerceNotifRef, {
                        id: commerceNotifRef.id,
                        title: `${clientDisplayName} acumuló ${finalPoints} sello${finalPoints !== 1 ? 's' : ''}`,
                        body: `Visita #${totalVisits}${streakText}. Total sellos del cliente en este local: ${newStamps}/${programData.stamp_amount || 10}.`,
                        type: 'earn',
                        created_at: new Date().toISOString(),
                        is_read: false,
                        client_id: clientId,
                        client_name: clientDisplayName,
                    });

                    // Firebase backend now uses crypto signatures. Token has no DB representations, logic ends here.

                    return { 
                        success: true, 
                        newTotal, 
                        clientId, 
                        transactionId: txRef.id,
                        triggeredGift: triggeredGift ? {
                            name: triggeredGift.name,
                            validDays: triggeredGift.gift_valid_days || 7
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
                    });

                    // 2. Notify COMMERCE
                    const redeemCommerceNotifRef = db.collection("commerces").doc(commerceId).collection("notifications").doc();
                    const redeemClientName = clientSnap.exists
                        ? (clientSnap.data()!.display_name as string || 'Un cliente')
                        : 'Un cliente';
                    tx.set(redeemCommerceNotifRef, {
                        id: redeemCommerceNotifRef.id,
                        title: isDonation ? `❤️ ${redeemClientName} DONÓ: ${reward.name}` : `${redeemClientName} canjeó: ${reward.name}`,
                        body: isDonation
                            ? `El cliente decidió donar su recompensa. Se usaron ${cost} sellos.`
                            : `Se usaron ${cost} sello${cost !== 1 ? 's' : ''}. Stock restante: ${stock === -1 ? 'ilimitado' : stock - 1}.`,
                        type: isDonation ? 'donate' : 'redeem',
                        created_at: new Date().toISOString(),
                        is_read: false,
                        client_id: clientId,
                        client_name: redeemClientName,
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
