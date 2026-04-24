const admin = require("firebase-admin");

process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8080";
process.env.FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099";

admin.initializeApp({
  projectId: "demo-fidelidapp",
});

const db = admin.firestore();
const auth = admin.auth();

const validTiers = ["novato", "bronce", "plata", "oro", "platino"];

async function setTier() {
  const args = process.argv.slice(2);
  if (args.length < 2) {
    console.log("Uso: node set_tier.js <email> <tier>");
    console.log(`Tiers válidos: ${validTiers.join(", ")}`);
    process.exit(1);
  }

  const email = args[0];
  const tier = args[1].toLowerCase();

  if (!validTiers.includes(tier)) {
    console.log(`Nivel inválido. Usa uno de: ${validTiers.join(", ")}`);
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

    await clientRef.update({ tier: tier });

    console.log(`✅ Éxito: Se actualizó el nivel de ${email} a [${tier.toUpperCase()}].`);
    process.exit(0);
  } catch (error) {
    console.error("Error:", error.message);
    process.exit(1);
  }
}

setTier();
