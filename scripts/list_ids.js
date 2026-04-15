/**
 * scripts/list_ids.js
 */
const admin = require('../functions/node_modules/firebase-admin');
process.env.FIRESTORE_EMULATOR_HOST = 'localhost:8080';
admin.initializeApp({ projectId: 'fidelidapp-kgalth' });
const db = admin.firestore();

async function list() {
  const clients = await db.collection('clients').limit(1).get();
  clients.forEach(doc => console.log(`CLIENT_ID: ${doc.id}`));

  const commerces = await db.collection('commerces').limit(1).get();
  commerces.forEach(doc => console.log(`COMMERCE_ID: ${doc.id}`));
}
list();
