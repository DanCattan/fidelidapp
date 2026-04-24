const admin = require("firebase-admin");

process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8080";
process.env.FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099";

admin.initializeApp({
  projectId: "demo-fidelidapp",
});

const db = admin.firestore();
const auth = admin.auth();

async function addStamps() {
  const args = process.argv.slice(2);
  if (args.length < 2) {
    console.log("Uso: node add_stamps.js <email> <cantidad>");
    process.exit(1);
  }

  const email = args[0];
  const amount = parseInt(args[1], 10);

  if (isNaN(amount) || amount <= 0) {
    console.log("La cantidad debe ser un número positivo.");
    process.exit(1);
  }

  try {
    const userRecord = await auth.getUserByEmail(email);
    const uid = userRecord.uid;

    const clientRef = db.collection("clients").doc(uid);
    const doc = await clientRef.get();

    if (!doc.exists) {
      console.log(`No se encontró perfil de cliente para UID: ${uid}`);
      process.exit(1);
    }

    const currentPoints = doc.data().total_points || 0;
    const newPoints = currentPoints + amount;

    await clientRef.update({ total_points: newPoints });

    console.log(`✅ Éxito: Se añadieron ${amount} sellos a ${email}. Nuevo total: ${newPoints} sellos.`);
    process.exit(0);
  } catch (error) {
    console.error("Error:", error.message);
    process.exit(1);
  }
}

addStamps();
