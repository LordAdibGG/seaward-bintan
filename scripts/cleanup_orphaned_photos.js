/**
 * SeaWard: Skrip Pembersihan Foto Yatim & Retensi Foto Ditolak (NFR-20, NFR-21, BR-15, Lampiran A)
 * 
 * Fungsi:
 * 1. Membandingkan daftar file di Cloudinary folder 'seaward_reports' dengan dokumen 'FotoLaporan' (id_berkas)
 * 2. Menghapus foto yatim (file di Cloudinary yang tidak terhubung ke dokumen Firestore)
 * 3. Menghapus file foto laporan berstatus Ditolak yang waktu_verifikasi > 30 hari (BR-15)
 * 4. Membersihkan dokumen KuotaHarian yang berusia lebih dari 7 hari (Lampiran A)
 * 
 * Penggunaan:
 *   node cleanup_orphaned_photos.js
 */

const admin = require('firebase-admin');
const cloudinary = require('cloudinary').v2;
const path = require('path');

// 1. Inisialisasi Firebase Admin
const serviceAccountPath = process.env.FIREBASE_SERVICE_ACCOUNT || path.join(__dirname, 'serviceAccountKey.json');
try {
  const serviceAccount = require(serviceAccountPath);
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  });
} catch (e) {
  console.error('Harap sediakan serviceAccountKey.json di direktori scripts.');
  process.exit(1);
}

const db = admin.firestore();

// 2. Inisialisasi Cloudinary Admin (menggunakan API Key & Secret di sisi server/developer)
cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME || 'YOUR_CLOUD_NAME',
  api_key: process.env.CLOUDINARY_API_KEY || 'YOUR_API_KEY',
  api_secret: process.env.CLOUDINARY_API_SECRET || 'YOUR_API_SECRET',
  secure: true,
});

async function runCleanup() {
  console.log('=== MEMULAI PEMBERSIHAN BERKALA SEAWARD ===\n');

  // A. Hapus berkas foto laporan ditolak yang berusia lebih dari 30 hari (BR-15)
  console.log('[1/3] Memeriksa retensi foto laporan berstatus Ditolak > 30 hari...');
  const thirtyDaysAgo = new Date();
  thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

  const rejectedReports = await db.collection('LaporanBiota')
    .where('status_verifikasi', '==', 'ditolak')
    .where('waktu_verifikasi', '<=', admin.firestore.Timestamp.fromDate(thirtyDaysAgo))
    .get();

  let rejectedPhotosDeleted = 0;
  for (const doc of rejectedReports.docs) {
    const reportId = doc.id;
    const photosSnap = await db.collection('FotoLaporan')
      .where('id_laporan', '==', reportId)
      .get();

    for (const pDoc of photosSnap.docs) {
      const publicId = pDoc.data().id_berkas;
      if (publicId) {
        try {
          await cloudinary.uploader.destroy(publicId);
          await pDoc.ref.delete();
          rejectedPhotosDeleted++;
        } catch (err) {
          console.error(`Gagal menghapus foto ${publicId}:`, err.message);
        }
      }
    }
  }
  console.log(`-> Berhasil membersihkan ${rejectedPhotosDeleted} foto dari laporan ditolak > 30 hari.\n`);

  // B. Hapus dokumen KuotaHarian yang lebih lama dari 7 hari (Lampiran A)
  console.log('[2/3] Membersihkan rekaman KuotaHarian kadaluwarsa (> 7 hari)...');
  const sevenDaysAgo = new Date();
  sevenDaysAgo.setDate(sevenDaysAgo.getDate() - 7);
  const sevenDaysAgoStr = sevenDaysAgo.toISOString().split('T')[0];

  const quotaSnap = await db.collection('KuotaHarian')
    .where('tanggal', '<', sevenDaysAgoStr)
    .get();

  const batch = db.batch();
  quotaSnap.docs.forEach((doc) => batch.delete(doc.ref));
  await batch.commit();
  console.log(`-> Berhasil membersihkan ${quotaSnap.size} dokumen kuota lama.\n`);

  // C. Deteksi dan pembersihan foto yatim (NFR-20)
  console.log('[3/3] Memeriksa foto yatim di Cloudinary folder seaward_reports...');
  try {
    const activePhotosSnap = await db.collection('FotoLaporan').get();
    const activePublicIds = new Set(activePhotosSnap.docs.map((d) => d.data().id_berkas));

    // Ambil daftar file di Cloudinary
    const cldResults = await cloudinary.api.resources({
      type: 'upload',
      prefix: 'seaward_reports/',
      max_results: 500,
    });

    let orphanedCount = 0;
    for (const res of cldResults.resources) {
      if (!activePublicIds.has(res.public_id)) {
        await cloudinary.uploader.destroy(res.public_id);
        orphanedCount++;
        console.log(`  Dihapus foto yatim: ${res.public_id}`);
      }
    }
    console.log(`-> Berhasil membersihkan ${orphanedCount} foto yatim dari Cloudinary.\n`);
  } catch (err) {
    console.warn('Peringatan pada pemeriksaan Cloudinary:', err.message);
  }

  console.log('=== PEMBERSIHAN BERKALA SELESAI ===');
}

runCleanup();
