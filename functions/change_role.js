const admin = require('./node_modules/firebase-admin');

// check if emulator is running by environment or just by trying
process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8080";
process.env.FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099";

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
    console.log("Attempted emulator, but got error: ", e.message);
    console.log("If this isn't an emulator, try running without emulator env vars.");
  }
}
main();
