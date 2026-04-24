const admin = require("firebase-admin");

process.env.FIRESTORE_EMULATOR_HOST = "localhost:8080";
process.env.FIREBASE_AUTH_EMULATOR_HOST = "localhost:9099";

admin.initializeApp({
  projectId: "fidelidapp-kgalth",
});

const db = admin.firestore();
const auth = admin.auth();

const users = [
  {
    email: "dan.cattang@gmail.com",
    password: "Cattan80",
    displayName: "Dan Client Test",
    role: "client",
  },
  
   
];

async function seed() {
  console.log("🚀 Iniciando carga de cuentas de prueba...");

  for (const userData of users) {
    try {
      console.log(`\n--- Procesando: ${userData.email} ---`);
      
      // 1. Create Auth User
      let userRecord;
      try {
        userRecord = await auth.getUserByEmail(userData.email);
        console.log("⚠️ El usuario ya existe en Auth. Actualizando datos de Firestore...");
      } catch (e) {
        userRecord = await auth.createUser({
          email: userData.email,
          password: userData.password,
          displayName: userData.displayName,
        });
        console.log("✅ Usuario creado en Auth.");
      }

      const uid = userRecord.uid;
      const now = new Date().toISOString();
      const batch = db.batch();

      // 2. Base User Doc
      batch.set(db.collection("users").doc(uid), {
        id: uid,
        email: userData.email,
        display_name: userData.displayName,
        role: userData.role,
        created_at: now,
      });

      if (userData.role === "client") {
        // 3. Client Profile
        batch.set(db.collection("clients").doc(uid), {
          id: uid,
          user_id: uid,
          display_name: userData.displayName,
          email: userData.email,
          total_points: 0,
          tier: "bronze",
          joined_at: now,
        });
        console.log("✅ Perfil de Cliente preparado en Batch.");
      } else {
        // 4. Commerce Profile
        batch.set(db.collection("commerces").doc(uid), {
          id: uid,
          owner_id: uid,
          name: userData.displayName,
          category: "General",
          subscription_status: "active",
          subscription_expiry: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString(),
          created_at: now,
          accepts_donations: false,
          has_points_system: true,
        });

        // 5. Default Loyalty Program
        const programRef = db.collection("loyalty_programs").doc();
        batch.set(programRef, {
          id: programRef.id,
          commerce_id: uid,
          name: "Programa de Bienvenida",
          description: "¡Gracias por visitarnos!",
          points_per_unit: 1,
          stamp_amount: 10,
          is_active: true,
          created_at: now,
        });
        console.log("✅ Perfil de Comercio y Programa preparados en Batch.");
      }

      await batch.commit();
      console.log(`✔️ Éxito total para ${userData.email}`);

    } catch (error) {
      console.error(`❌ Error con ${userData.email}:`, error.message);
    }
  }

  console.log("\n🏁 Carga completada. Ya puedes loguearte en la app.");
  process.exit(0);
}

seed();
