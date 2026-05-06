const admin = require('firebase-admin');
const serviceAccount = require('../functions/service-account.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

async function run() {
  const db = admin.firestore();
  const docs = await db.collection('commerces').limit(1).get();
  if (docs.empty) {
    console.log('No commerces found.');
    return;
  }
  const commerce = docs.docs[0].data();
  console.log('Commerce ID:', docs.docs[0].id);
  console.log('Gamification Settings:', JSON.stringify(commerce.gamification_settings, null, 2));
}

run().catch(console.error).finally(() => process.exit(0));
