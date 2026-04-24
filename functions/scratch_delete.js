const admin = require('firebase-admin');
process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
admin.initializeApp({ projectId: 'demo-fidelidapp' });

const db = admin.firestore();

async function deleteQueryBatch(query, resolve) {
  const snapshot = await query.get();

  const batchSize = snapshot.size;
  if (batchSize === 0) {
    resolve();
    return;
  }

  const batch = db.batch();
  snapshot.docs.forEach((doc) => {
    batch.delete(doc.ref);
  });
  await batch.commit();

  process.nextTick(() => {
    deleteQueryBatch(query, resolve);
  });
}

async function clearNotifications() {
  console.log('Cleaning clients notifications...');
  const clientsSnap = await db.collection('clients').get();
  for (const doc of clientsSnap.docs) {
    const notifRef = db.collection('clients').doc(doc.id).collection('notifications');
    await new Promise((resolve, reject) => {
      deleteQueryBatch(notifRef.limit(50), resolve).catch(reject);
    });
  }

  console.log('Cleaning commerces notifications...');
  const commercesSnap = await db.collection('commerces').get();
  for (const doc of commercesSnap.docs) {
    const notifRef = db.collection('commerces').doc(doc.id).collection('notifications');
    await new Promise((resolve, reject) => {
      deleteQueryBatch(notifRef.limit(50), resolve).catch(reject);
    });
  }

  console.log('Cleanup complete.');
  process.exit(0);
}

clearNotifications().catch(console.error);
