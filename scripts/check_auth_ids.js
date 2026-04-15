/**
 * scripts/check_auth_ids.js
 */
const admin = require('../functions/node_modules/firebase-admin');
process.env.FIRESTORE_EMULATOR_HOST = 'localhost:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST = 'localhost:9099';

admin.initializeApp({ projectId: 'fidelidapp-kgalth' });

const db = admin.firestore();
const auth = admin.auth();

async function run() {
  console.log('--- USERS (Auth) ---');
  const userList = await auth.listUsers();
  userList.users.forEach(u => {
    console.log(`AUTH_UID: ${u.uid} | Email: ${u.email}`);
  });

  console.log('\n--- CLIENTS (Firestore) ---');
  const clients = await db.collection('clients').get();
  clients.forEach(doc => {
    const data = doc.data();
    console.log(`DOC_ID: ${doc.id} | USER_ID: ${data.user_id} | Name: ${data.display_name} | Pts: ${data.total_points}`);
  });

  console.log('\n--- USERS (Firestore) ---');
  const users = await db.collection('users').get();
  users.forEach(doc => {
    const data = doc.data();
    console.log(`DOC_ID: ${doc.id} | Role: ${data.role}`);
  });
}

run();
