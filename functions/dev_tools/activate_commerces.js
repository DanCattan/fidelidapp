
const admin = require('firebase-admin');
const serviceAccount = require('../.firebase/service-account.json'); // Might not exist
// Using default credentials or emulator
process.env.FIRESTORE_EMULATOR_HOST = 'localhost:8080'; 

admin.initializeApp({
  projectId: 'fidelidapp-stg'
});

const db = admin.firestore();

async function activateAllCommerces() {
  console.log('--- Activating all commerces for testing ---');
  const snap = await db.collection('commerces').get();
  const batch = db.batch();
  
  snap.forEach(doc => {
    console.log(`Activating commerce: ${doc.id} (${doc.data().name})`);
    batch.update(doc.ref, { subscription_status: 'active' });
  });
  
  await batch.commit();
  console.log('Done!');
}

activateAllCommerces().catch(console.error);
