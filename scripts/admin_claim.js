/**
 * SeaWard: Admin Custom Claims Assignment Script (SRS BR-06, Lampiran A)
 * 
 * Penggunaan:
 *   node admin_claim.js <USER_UID_OR_EMAIL>
 * 
 * Catatan Keamanan:
 * - Script ini dijalankan HANYA di lingkungan pengembang / komputer berwenang
 * - Menggunakan serviceAccountKey.json yang TIDAK PERNAH dimasukkan ke repository (NFR-28)
 */

const admin = require('firebase-admin');
const path = require('path');

// Pastikan serviceAccountKey.json ada di folder scripts/ atau root
const serviceAccountPath = process.env.FIREBASE_SERVICE_ACCOUNT || path.join(__dirname, 'serviceAccountKey.json');

try {
  const serviceAccount = require(serviceAccountPath);
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  });
} catch (e) {
  console.error('Error: serviceAccountKey.json tidak ditemukan.');
  console.error('Unduh service account key dari Firebase Console > Project Settings > Service accounts.');
  process.exit(1);
}

async function setAdminClaim(identifier) {
  try {
    let userRecord;
    if (identifier.includes('@')) {
      userRecord = await admin.auth().getUserByEmail(identifier);
    } else {
      userRecord = await admin.auth().getUser(identifier);
    }

    // Set custom claims { admin: true }
    await admin.auth().setCustomUserClaims(userRecord.uid, { admin: true });

    // Update profil di Firestore
    const db = admin.firestore();
    await db.collection('Pengguna').doc(userRecord.uid).update({
      peran: 'admin',
    });

    console.log(`Sukses: Peran admin berhasil diberikan kepada akun:`);
    console.log(`  UID   : ${userRecord.uid}`);
    console.log(`  Email : ${userRecord.email}`);
    console.log(`  Peran : admin`);
    console.log(`Pengguna harus logout dan login ulang agar custom claim aktif.`);
  } catch (error) {
    console.error('Gagal memberikan peran admin:', error.message);
  }
}

const target = process.argv[2];
if (!target) {
  console.log('Penggunaan: node admin_claim.js <EMAIL_ATAU_UID>');
  process.exit(1);
}

setAdminClaim(target);
