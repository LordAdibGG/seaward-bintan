/**
 * Script CLI untuk menarik seluruh akun pengguna dari Firebase Authentication & Firestore
 * ke tabel `users` MySQL Laragon sekaligus (tanpa perlu login satu per satu).
 *
 * Prasyarat:
 *   Taruh file `serviceAccountKey.json` (unduh dari Firebase Console > Project Settings >
 *   Service Accounts > Generate new private key) ke folder `backend/serviceAccountKey.json`.
 *
 * Cara pakai:
 *   cd backend
 *   npm.cmd run sync-users
 */
const { pool } = require('../src/config/db');
const {
  initFirebaseAdmin,
  hasServiceAccountCredential,
} = require('../src/config/firebase');
const { syncFirebaseUsersToMysql } = require('../src/services/userSyncService');

async function main() {
  initFirebaseAdmin();

  if (!hasServiceAccountCredential()) {
    console.error(
      '[GAGAL] File backend/serviceAccountKey.json belum ditemukan.\n' +
        'Langkah cepat:\n' +
        '1. Buka Firebase Console -> Project Settings -> Service accounts.\n' +
        '2. Klik "Generate new private key" untuk mengunduh JSON.\n' +
        '3. Simpan file tersebut sebagai: backend/serviceAccountKey.json\n' +
        '4. Jalankan ulang: npm.cmd run sync-users'
    );
    process.exit(1);
  }

  const result = await syncFirebaseUsersToMysql([]);
  console.log(
    `[SUKSES] Sinkronisasi selesai!\n` +
      `- Diproses           : ${result.totalProcessed} akun Firebase\n` +
      `- User baru ditambah : ${result.insertedCount}\n` +
      `- User diperbarui    : ${result.updatedCount}\n` +
      `- Total di MySQL kini: ${result.totalUsersInMysql} user`
  );
}

main()
  .catch((err) => {
    console.error('[GAGAL] Error saat sinkronisasi user:', err.message);
    process.exitCode = 1;
  })
  .finally(async () => {
    await pool.end();
  });
