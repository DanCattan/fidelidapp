const admin = require('./node_modules/firebase-admin');

admin.initializeApp({ projectId: "fidelidapp-dev" });

async function main() {
  const email = 'dan.cattang@gmail.com';
  try {
    const userRecord = await admin.auth().getUserByEmail(email);
    console.log(`Found user: ${userRecord.uid}`);
    const db = admin.firestore();
    const docRef = db.collection('users').doc(userRecord.uid);
    const doc = await docRef.get();
    if (!doc.exists) {
        console.log("No user document in Firestore.");
        return;
    }
    const currentRole = doc.data().role;
    const newRole = currentRole === 'commerce' ? 'client' : 'commerce';
    await docRef.update({ role: newRole });
    console.log(`Successfully changed role from ${currentRole} to ${newRole}`);
  } catch (e) {
    console.log("Error: ", e.message);
  }
}
main();
