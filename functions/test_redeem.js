const { initializeApp } = require('firebase/app');
const { getAuth, signInWithEmailAndPassword, createUserWithEmailAndPassword, connectAuthEmulator } = require('firebase/auth');
const { getFunctions, httpsCallable, connectFunctionsEmulator } = require('firebase/functions');

const admin = require('firebase-admin');
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
const adminApp = admin.initializeApp({ projectId: "fidelidapp-kgalth" });
const db = admin.firestore();

// Initialize Firebase SDK pointing to emulators
const firebaseConfig = { projectId: "fidelidapp-kgalth", apiKey: "fake-api-key", appId: "1:123456789012:web:1234567890abcdef" };
const app = initializeApp(firebaseConfig);
const auth = getAuth(app);
const functions = getFunctions(app, 'us-central1');

connectFunctionsEmulator(functions, '127.0.0.1', 5001);
connectAuthEmulator(auth, 'http://127.0.0.1:9099');

async function runTest() {
  try {
    console.log("🚀 Starting Redeem Reward Test Logic...");
    
    // 1. Create a Commerce Owner Account
    console.log("👤 Creating Commerce Owner...");
    let ownerCred;
    try {
      ownerCred = await createUserWithEmailAndPassword(auth, "owner@test.com", "password123");
    } catch(e) {
      ownerCred = await signInWithEmailAndPassword(auth, "owner@test.com", "password123");
    }
    const ownerId = ownerCred.user.uid;

    // Create a Commerce and a Program
    console.log(`🏪 Creating Commerce and Program under ownerId: ${ownerId}...`);
    const commerceId = "test_commerce_1";
    await db.collection("commerces").doc(commerceId).set({
      owner_id: ownerId,
      name: "Test Commerce",
      subscription_status: "active",
      subscription_expiry: admin.firestore.Timestamp.fromDate(new Date(Date.now() + 86400000)),
    });

    const programId = "test_program_1";
    const rewardId = "test_reward_1";
    await db.collection("loyalty_programs").doc(programId).set({
      commerce_id: commerceId,
      name: "Test Loyalty Program",
      is_active: true,
      points_per_unit: 10,
      rewards: [{
        id: rewardId,
        name: "Free Coffee",
        points_cost: 50,
        stock: 100,
        is_active: true
      }]
    });

    // 2. Create a Client Account (they must be authenticated to generate a token)
    console.log("👤 Creating Client...");
    let clientCred;
    try {
      clientCred = await createUserWithEmailAndPassword(auth, "client@test.com", "password123");
    } catch(e) {
      clientCred = await signInWithEmailAndPassword(auth, "client@test.com", "password123");
    }
    const clientId = clientCred.user.uid;

    // Set up client progress (Client needs at least 50 stamps to redeem!)
    await db.collection("clients").doc(clientId).set({
      total_points: 1000,
      tier: "bronze"
    });
    const progressId = `${clientId}_${commerceId}`;
    await db.collection("client_commerce_progress").doc(progressId).set({
      client_id: clientId,
      commerce_id: commerceId,
      current_stamps: 60, // Enought to redeem a 50 stamp reward
      total_exp: 1000,
      redemptions_count: 0
    });
    console.log("✅ Database initialized for test");

    // 3. Client Generates QR Token
    console.log("📱 Client requests a QR token for redeeming...");
    const generateQrToken = httpsCallable(functions, 'generateQrToken');
    const qrRes = await /* as client */ generateQrToken({ action: 'redeem', programId, rewardId });
    const qrToken = qrRes.data.token;
    console.log(`🎟️ QR Token generated: ${qrToken}`);

    // Switch back to Commerce Owner
    console.log("🔄 Switching back to Commerce Owner auth...");
    await signInWithEmailAndPassword(auth, "owner@test.com", "password123");

    // 4. Commerce Scans and Processes Transaction
    console.log("📷 Commerce calls processTransaction('redeem')...");
    const processTransaction = httpsCallable(functions, 'processTransaction');
    
    console.log("... waiting a moment");
    await new Promise(r => setTimeout(r, 1000));

    const result = await processTransaction({
      type: 'redeem',
      qrToken: qrToken,
      programId: programId,
      rewardId: rewardId
    });

    console.log("🎉 Redemption Successful! Response:", result.data);

    // 5. Verify the updates
    console.log("🔍 Verifying final state...");
    const progressSnap = await db.collection("client_commerce_progress").doc(progressId).get();
    console.log(`Remaining Stamps: ${progressSnap.data().current_stamps} (Expected: 10)`);
    console.log(`Total Redemptions: ${progressSnap.data().redemptions_count} (Expected: 1)`);

    const clientSnap = await db.collection("clients").doc(clientId).get();
    console.log(`Global Total Exp: ${clientSnap.data().total_points} (Expected: 1000 - should not decrease)`);

    process.exit(0);

  } catch(e) {
    if (e.details || e.message) {
      console.error("❌ Test Failed:", e.message || e);
    } else {
      console.error("❌ Test Failed:", e);
    }
    process.exit(1);
  }
}

runTest();
