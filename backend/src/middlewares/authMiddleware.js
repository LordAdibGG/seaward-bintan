const { admin, hasServiceAccountCredential } = require('../config/firebase');
const { pool } = require('../config/db');
const ApiError = require('../utils/apiError');

function extractBearerToken(req) {
  const authHeader = req.headers.authorization || req.headers.Authorization;
  if (!authHeader || typeof authHeader !== 'string') {
    return null;
  }
  const parts = authHeader.split(' ');
  if (parts.length !== 2 || parts[0].toLowerCase() !== 'bearer' || !parts[1]) {
    return null;
  }
  return parts[1].trim();
}

/**
 * Verifikasi Firebase ID Token saja (digunakan pada endpoint POST /api/auth/sync
 * saat baris user di MySQL mungkin belum dibuat).
 */
async function verifyFirebaseTokenOnly(req, res, next) {
  try {
    const token = extractBearerToken(req);
    if (!token) {
      throw new ApiError(
        401,
        'Token autentikasi tidak ditemukan pada header Authorization.',
        'MISSING_TOKEN'
      );
    }

    const checkRevoked = hasServiceAccountCredential();
    const decodedToken = await admin.auth().verifyIdToken(token, checkRevoked);
    req.firebaseUser = decodedToken;
    next();
  } catch (error) {
    if (error instanceof ApiError) {
      return next(error);
    }
    return next(
      new ApiError(
        401,
        'Sesi login telah berakhir atau token Firebase tidak valid. Silakan login kembali.',
        'INVALID_FIREBASE_TOKEN'
      )
    );
  }
}

/**
 * Middleware wajib login:
 * 1. Verifikasi Firebase ID Token menggunakan firebase-admin
 * 2. Ambil baris pengguna dari tabel `users` di MySQL berdasarkan firebase_uid
 * 3. Pastikan akun berstatus 'aktif'
 */
async function requireAuth(req, res, next) {
  try {
    const token = extractBearerToken(req);
    if (!token) {
      throw new ApiError(
        401,
        'Token autentikasi wajib disertakan (Authorization: Bearer <token>).',
        'MISSING_TOKEN'
      );
    }

    let decodedToken;
    try {
      const checkRevoked = hasServiceAccountCredential();
      decodedToken = await admin.auth().verifyIdToken(token, checkRevoked);
    } catch (verifyErr) {
      throw new ApiError(
        401,
        'Token Firebase tidak valid atau sudah kedaluwarsa.',
        'INVALID_FIREBASE_TOKEN'
      );
    }

    const [rows] = await pool.execute(
      `SELECT id, firebase_uid, nama, email, foto, nomor_telepon, latar_belakang,
              auth_providers, role, status_akun, points, created_at, updated_at
       FROM users
       WHERE firebase_uid = ?
       LIMIT 1`,
      [decodedToken.uid]
    );

    if (rows.length === 0) {
      throw new ApiError(
        401,
        'Profil pengguna belum disinkronkan di server. Panggil /api/auth/sync terlebih dahulu.',
        'USER_NOT_SYNCED'
      );
    }

    const dbUser = rows[0];
    if (dbUser.status_akun !== 'aktif') {
      throw new ApiError(
        403,
        'Akun Anda telah dinonaktifkan oleh Administrator.',
        'ACCOUNT_DEACTIVATED'
      );
    }

    req.firebaseUser = decodedToken;
    req.dbUser = dbUser;
    next();
  } catch (error) {
    next(error);
  }
}

/**
 * Middleware otorisasi Admin:
 * Memeriksa kolom `role` MURNI dari database MySQL (`req.dbUser.role`),
 * TIDAK PERNAH mempercayai klaim role dari request body / query client.
 */
function requireAdmin(req, res, next) {
  if (!req.dbUser) {
    return next(
      new ApiError(401, 'Pengguna belum terautentikasi.', 'UNAUTHENTICATED')
    );
  }

  if (req.dbUser.role !== 'admin') {
    return next(
      new ApiError(
        403,
        'Akses ditolak: Anda tidak memiliki hak akses Administrator.',
        'FORBIDDEN_ADMIN_ONLY'
      )
    );
  }

  return next();
}

module.exports = {
  verifyFirebaseTokenOnly,
  requireAuth,
  requireAdmin,
};
