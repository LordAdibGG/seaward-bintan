/**
 * SeaWard Scheduled Retention & Cleanup Script (BR-15 & KuotaHarian > 30 hari)
 *
 * 1. Menghapus dokumen `FotoLaporan` (inline Base64) untuk laporan berstatus 'ditolak'
 *    yang sudah melewati retensi 30 hari sejak `waktu_verifikasi`.
 * 2. Menghapus dokumen `KuotaHarian` yang lebih tua dari 30 hari.
 * 3. Menggunakan batch bertahap (maks 450 operasi per batch) sesuai batas Firestore.
 *
 * Cara pakai:
 *   node scripts/cleanup_orphaned_photos.js
 */
const path = require('path');
const fs = require('fs');
const admin = require('../backend/node_modules/firebase-admin');

const serviceAccountPath = path.resolve(__dirname, '../backend/serviceAccountKey.json');
if (!fs.existsSync(serviceAccountPath)) {
  console.error('[ERROR] backend/serviceAccountKey.json tidak ditemukan.');
  process.exit(1);
}

const serviceAccount = JSON.parse(fs.readFileSync(serviceAccountPath, 'utf8'));
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: serviceAccount.project_id,
});

const db = admin.firestore();

async function commitDeleteRefsInChunks(refs) {
  const CHUNK_SIZE = 450;
  let totalDeleted = 0;
  for (let i = 0; i < refs.length; i += CHUNK_SIZE) {
    const batch = db.batch();
    const slice = refs.slice(i, i + CHUNK_SIZE);
    for (const ref of slice) {
      batch.delete(ref);
    }
    await batch.commit();
    totalDeleted += slice.length;
  }
  return totalDeleted;
}

async function runCleanup() {
  const cutoffDate = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);
  const cutoffTs = admin.firestore.Timestamp.fromDate(cutoffDate);
  const cutoffDateStr = cutoffDate.toISOString().slice(0, 10);

  console.log(`[Cleanup] Memulai pembersihan retensi > 30 hari (batas: ${cutoffDate.toISOString()})`);

  // 1. Bersihkan FotoLaporan dari laporan ditolak > 30 hari (BR-15)
  const rejectedSnap = await db
    .collection('LaporanBiota')
    .where('status_verifikasi', '==', 'ditolak')
    .where('waktu_verifikasi', '<=', cutoffTs)
    .get();

  const photoRefsToDelete = [];
  for (const reportDoc of rejectedSnap.docs) {
    const photosSnap = await db
      .collection('FotoLaporan')
      .where('id_laporan', '==', reportDoc.id)
      .get();
    for (const pDoc of photosSnap.docs) {
      photoRefsToDelete.push(pDoc.ref);
    }
  }

  const deletedPhotos = await commitDeleteRefsInChunks(photoRefsToDelete);
  console.log(`[Cleanup] ${deletedPhotos} dokumen FotoLaporan kadaluwarsa dihapus.`);

  // 2. Bersihkan KuotaHarian > 30 hari
  const quotaSnap = await db
    .collection('KuotaHarian')
    .where('tanggal_wib', '<', cutoffDateStr)
    .get();

  const deletedQuotas = await commitDeleteRefsInChunks(
    quotaSnap.docs.map((d) => d.ref)
  );
  console.log(`[Cleanup] ${deletedQuotas} dokumen KuotaHarian lama dihapus.`);

  console.log('[Cleanup] Selesai dengan sukses.');
}

runCleanup()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('[Cleanup] Gagal:', err);
    process.exit(1);
  });
