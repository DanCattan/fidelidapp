/**
 * scripts/seed_tier_test_data.js
 */
const admin = require('../functions/node_modules/firebase-admin');

// Point to the local emulator
process.env.FIRESTORE_EMULATOR_HOST = 'localhost:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST = 'localhost:9099';

admin.initializeApp({
  projectId: 'fidelidapp-kgalth', 
});

const db = admin.firestore();

async function seedData() {
  const args = process.argv.slice(2);
  if (args.length < 4) {
    console.log('Usage: node seed_tier_test_data.js <clientId> <points> <commerceId> <exp>');
    process.exit(1);
  }

  const [clientId, points, commerceId, exp] = args;

  console.log(`🚀 Seeding ROBUST level data for Client: ${clientId}, Commerce: ${commerceId}...`);

  try {
    // 0. Ensure role is 'client' in users collection
    // This is critical because providers like clientProgressStream skip non-clients
    await db.collection('users').doc(clientId).set({
      id: clientId,
      user_id: clientId,
      role: 'client',
    }, { merge: true });
    console.log(`✅ User Role: 'client'`);

    // 1. Update Global Points/Tier in clients collection
    const globalTier = getGlobalTier(parseInt(points));
    await db.collection('clients').doc(clientId).set({
      user_id: clientId,
      email: 'dev@test.com', // Required by DTO
      display_name: 'Dev Tester', // Required by DTO (mismatch was 'name')
      total_points: parseInt(points),
      tier: globalTier,
      joined_at: new Date().toISOString(), // Required by DTO
    }, { merge: true });
    console.log(`✅ Global: ${points} pts -> ${globalTier}`);

    // 2. Update Commerce EXP/Tier in client_commerce_progress
    const commerceTier = getCommerceTier(parseInt(exp));
    const progressId = `${clientId}_${commerceId}`;
    
    // Simulate stamps relative to EXP
    const stamps = Math.min(10, Math.floor(parseInt(exp) / 10));

    // Ensure Commerce has points system enabled
    await db.collection('commerces').doc(commerceId).set({
      has_points_system: true,
    }, { merge: true });

    await db.collection('client_commerce_progress').doc(progressId).set({
      client_id: clientId,
      commerce_id: commerceId,
      total_exp: parseInt(exp),
      current_tier: commerceTier,
      current_stamps: stamps,
      redemptions_count: 0, // Required by DTO if new doc
      has_liked: true, // Required by DTO if new doc
      current_streak: 1, // Required by DTO if new doc
    }, { merge: true });
    console.log(`✅ Commerce: ${exp} exp -> ${commerceTier} (${stamps}/10 stamps)`);

    console.log('✨ Seeding complete. Refresh the app to see the changes.');
  } catch (error) {
    console.error('❌ Error seeding data:', error);
  }
}

function getGlobalTier(points) {
  if (points >= 12000) return 'leyenda';
  if (points >= 6000)  return 'diamante';
  if (points >= 3000)  return 'platino';
  if (points >= 1500)  return 'oro';
  if (points >= 700)   return 'plata';
  if (points >= 300)   return 'bronce';
  if (points >= 100)   return 'explorador';
  return 'novato';
}

function getCommerceTier(exp) {
  if (exp >= 300) return 'diamond';
  if (exp >= 150) return 'gold';
  if (exp >= 50) return 'silver';
  return 'bronze';
}

seedData();
