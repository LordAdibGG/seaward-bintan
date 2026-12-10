const { pool } = require('../config/db');
const {
  initFirebaseAdmin,
  hasServiceAccountCredential,
} = require('../config/firebase');

const VALID_BACKGROUNDS = new Set([
  'nelayan',
  'pelaku_wisata',
  'pelajar',
  'umum',
]);

function normalizeBackground(raw) {
  const value = String(raw || 'umum').trim().toLowerCase();
  return VALID_BACKGROUNDS.has(value) ? value : 'umum';
}

function normalizeStatus(raw, disabled = false) {
  if (disabled) return 'nonaktif';
  const value = String(raw || 'aktif').trim().toLowerCase();
  return value === 'nonaktif' ? 'nonaktif' : 'aktif';
}

function normalizeProviders(rawList) {
  const list = Array.isArray(rawList)
    ? rawList
    : String(rawList || '')
        .split(',')
        .map((s) => s.trim());
  const unique = [...new Set(list.map((s) => String(s || '').trim()).filter(Boolean))];
  return unique.length > 0 ? unique.join(',') : 'password';
}

function mergeProviders(existingStr, incomingStr) {
  const existing = String(existingStr || '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  const incoming = String(incomingStr || '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  const merged = [...new Set([...existing, ...incoming])];
  return merged.length > 0 ? merged.join(',') : 'password';
}

/**
 * Mengambil seluruh user langsung dari Firebase Authentication + Firestore Pengguna
 * apabila `backend/serviceAccountKey.json` (Firebase Admin SDK penuh) tersedia.
 */
async function fetchUsersFromFirebaseAdminSdk() {
  const admin = initFirebaseAdmin();
  if (!hasServiceAccountCredential()) {
    return [];
  }

  // 1. Ambil profil tambahan dari koleksi Firestore 'Pengguna' (opsional)
  const firestoreMap = new Map();
  try {
    const snap = await admin.firestore().collection('Pengguna').get();
    snap.forEach((doc) => {
      firestoreMap.set(doc.id, doc.data() || {});
    });
  } catch (err) {
    console.warn('[UserSync] Info membaca Firestore Pengguna:', err.message);
  }

  // 2. Iterasi seluruh akun dari Firebase Authentication (maks 1000 per halaman)
  const collected = new Map();
  let nextPageToken;
  do {
    const listResult = await admin.auth().listUsers(1000, nextPageToken);
    for (const userRecord of listResult.users) {
      const uid = userRecord.uid;
      const email = (userRecord.email || '').trim().toLowerCase();
      if (!uid || !email) continue;

      const fsData = firestoreMap.get(uid) || {};
      const providers = (userRecord.providerData || [])
        .map((p) => p.providerId)
        .filter(Boolean);

      const fallbackName = email.split('@')[0] || 'Pengguna SeaWard';
      const nama =
        (fsData.nama && String(fsData.nama).trim()) ||
        (userRecord.displayName && userRecord.displayName.trim()) ||
        fallbackName;

      collected.set(uid, {
        firebaseUid: uid,
        email,
        nama: nama.slice(0, 100),
        foto: fsData.foto || userRecord.photoURL || null,
        nomorTelepon: fsData.nomor_telepon || userRecord.phoneNumber || null,
        latarBelakang: normalizeBackground(fsData.latar_belakang),
        authProviders: normalizeProviders(providers),
        statusAkun: normalizeStatus(fsData.status_akun, userRecord.disabled),
        role:
          fsData.peran === 'admin' || userRecord.customClaims?.admin === true
            ? 'admin'
            : 'user',
      });
    }
    nextPageToken = listResult.pageToken;
  } while (nextPageToken);

  // 3. Sertakan juga dokumen Firestore 'Pengguna' yang mungkin belum masuk list
  for (const [uid, fsData] of firestoreMap.entries()) {
    if (collected.has(uid)) continue;
    const email = String(fsData.email || '').trim().toLowerCase();
    if (!uid || !email) continue;
    collected.set(uid, {
      firebaseUid: uid,
      email,
      nama: String(fsData.nama || email.split('@')[0] || 'Pengguna SeaWard').slice(0, 100),
      foto: fsData.foto || null,
      nomorTelepon: fsData.nomor_telepon || null,
      latarBelakang: normalizeBackground(fsData.latar_belakang),
      authProviders: 'password',
      statusAkun: normalizeStatus(fsData.status_akun),
      role: fsData.peran === 'admin' ? 'admin' : 'user',
    });
  }

  return Array.from(collected.values());
}

/**
 * Menyinkronkan daftar user dari Firebase Auth dan/atau Firestore client ke tabel `users` MySQL.
 * Tidak pernah menimpa `role` ('admin') maupun `points` user yang sudah ada di MySQL.
 */
async function syncFirebaseUsersToMysql(clientFirestoreUsers = []) {
  const sdkAvailable = hasServiceAccountCredential();
  const mergedByUid = new Map();

  // 1. Jika Firebase Admin SDK penuh aktif, tarik semua user dari Firebase Auth
  let sdkUsersCount = 0;
  if (sdkAvailable) {
    const sdkUsers = await fetchUsersFromFirebaseAdminSdk();
    sdkUsersCount = sdkUsers.length;
    for (const u of sdkUsers) {
      mergedByUid.set(u.firebaseUid, u);
    }
  }

  // 2. Gabungkan user dari koleksi Firestore 'Pengguna' yang dikirim oleh aplikasi Admin
  let clientUsersCount = 0;
  for (const raw of clientFirestoreUsers) {
    if (!raw || typeof raw !== 'object') continue;
    const uid = String(raw.firebaseUid || raw.id || '').trim();
    const email = String(raw.email || '').trim().toLowerCase();
    if (!uid || !email) continue;
    clientUsersCount++;

    const fallbackName = email.split('@')[0] || 'Pengguna SeaWard';
    const incoming = {
      firebaseUid: uid,
      email,
      nama: String(raw.nama || fallbackName).trim().slice(0, 100) || fallbackName,
      foto: raw.foto ? String(raw.foto).trim() : null,
      nomorTelepon: raw.nomorTelepon ? String(raw.nomorTelepon).trim().slice(0, 25) : null,
      latarBelakang: normalizeBackground(raw.latarBelakang),
      authProviders: normalizeProviders(raw.authProviders),
      statusAkun: normalizeStatus(raw.statusAkun),
      role: String(raw.role || '').toLowerCase() === 'admin' ? 'admin' : 'user',
    };

    const existingInMap = mergedByUid.get(uid);
    if (existingInMap) {
      mergedByUid.set(uid, {
        ...existingInMap,
        nama: existingInMap.nama || incoming.nama,
        foto: existingInMap.foto || incoming.foto,
        nomorTelepon: existingInMap.nomorTelepon || incoming.nomorTelepon,
        latarBelakang:
          existingInMap.latarBelakang !== 'umum'
            ? existingInMap.latarBelakang
            : incoming.latarBelakang,
        authProviders: mergeProviders(
          existingInMap.authProviders,
          incoming.authProviders
        ),
      });
    } else {
      mergedByUid.set(uid, incoming);
    }
  }

  let insertedCount = 0;
  let updatedCount = 0;

  for (const user of mergedByUid.values()) {
    const [existingRows] = await pool.execute(
      'SELECT id, firebase_uid, nama, foto, nomor_telepon, latar_belakang, auth_providers, role FROM users WHERE firebase_uid = ? OR email = ? LIMIT 1',
      [user.firebaseUid, user.email]
    );

    if (existingRows.length > 0) {
      const ex = existingRows[0];
      const nextProviders = mergeProviders(ex.auth_providers, user.authProviders);
      const nextNama = ex.nama && ex.nama.trim().length > 0 ? ex.nama : user.nama;
      const nextFoto = ex.foto || user.foto;
      const nextPhone = ex.nomor_telepon || user.nomorTelepon;
      const nextBg =
        ex.latar_belakang && ex.latar_belakang !== 'umum'
          ? ex.latar_belakang
          : user.latarBelakang;

      await pool.execute(
        `UPDATE users
         SET nama = ?,
             foto = ?,
             nomor_telepon = ?,
             latar_belakang = ?,
             auth_providers = ?
         WHERE id = ?`,
        [nextNama, nextFoto, nextPhone, nextBg, nextProviders, ex.id]
      );
      updatedCount++;
    } else {
      await pool.execute(
        `INSERT INTO users
          (firebase_uid, nama, email, foto, nomor_telepon, latar_belakang, auth_providers, role, status_akun, points)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0)`,
        [
          user.firebaseUid,
          user.nama,
          user.email,
          user.foto,
          user.nomorTelepon,
          user.latarBelakang,
          user.authProviders,
          user.role,
          user.statusAkun,
        ]
      );
      insertedCount++;
    }
  }

  const [[countRow]] = await pool.query('SELECT COUNT(*) AS total FROM users');
  const totalUsersInMysql = Number(countRow?.total || 0);

  let source = 'none';
  if (sdkUsersCount > 0 && clientUsersCount > 0) {
    source = 'combined';
  } else if (sdkUsersCount > 0) {
    source = 'firebase_admin_sdk';
  } else if (clientUsersCount > 0) {
    source = 'firestore_client';
  }

  return {
    source,
    hasServiceAccount: sdkAvailable,
    totalProcessed: mergedByUid.size,
    insertedCount,
    updatedCount,
    totalUsersInMysql,
  };
}

module.exports = {
  syncFirebaseUsersToMysql,
};
