const express = require('express');
const { z } = require('zod');
const { pool } = require('../config/db');
const {
  admin,
  hasServiceAccountCredential,
} = require('../config/firebase');
const {
  verifyFirebaseTokenOnly,
  requireAuth,
} = require('../middlewares/authMiddleware');
const { authSyncLimiter } = require('../middlewares/rateLimiters');
const ApiError = require('../utils/apiError');

const router = express.Router();

function formatUserResponse(row) {
  return {
    id: Number(row.id),
    firebaseUid: row.firebase_uid,
    nama: row.nama,
    email: row.email,
    foto: row.foto || null,
    nomorTelepon: row.nomor_telepon || null,
    latarBelakang: row.latar_belakang || 'umum',
    authProviders: (row.auth_providers || 'password')
      .split(',')
      .map((p) => p.trim())
      .filter(Boolean),
    role: row.role,
    statusAkun: row.status_akun,
    points: Number(row.points),
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

const syncBodySchema = z.object({
  nama: z.string().trim().min(1).max(100).optional(),
  nomorTelepon: z.string().trim().max(25).nullable().optional(),
  latarBelakang: z
    .enum(['nelayan', 'pelaku_wisata', 'pelajar', 'umum'])
    .optional(),
  linkedProviders: z.array(z.string().trim().min(1).max(40)).optional(),
});

/**
 * POST /api/auth/sync
 * Dipanggil Flutter tepat setelah login / daftar (Email maupun Google) atau setelah bind akun Google.
 * Otomatis membuat baris di tabel `users` MySQL jika belum ada (role='user', points=0),
 * atau memperbarui daftar auth_providers & foto jika sudah ada.
 * Role TIDAK PERNAH diterima dari client.
 */
router.post(
  '/auth/sync',
  authSyncLimiter,
  verifyFirebaseTokenOnly,
  async (req, res, next) => {
    try {
      const body = syncBodySchema.parse(req.body || {});
      const uid = req.firebaseUser.uid;

      let email = (req.firebaseUser.email || '').trim().toLowerCase();
      let displayName = body.nama || (req.firebaseUser.name || '').trim();
      let photoUrl = req.firebaseUser.picture || null;
      let providerIds = [];

      if (hasServiceAccountCredential()) {
        try {
          const fbRecord = await admin.auth().getUser(uid);
          email = (fbRecord.email || email).trim().toLowerCase();
          displayName =
            body.nama || (fbRecord.displayName || '').trim() || displayName;
          photoUrl = fbRecord.photoURL || photoUrl;
          providerIds = (fbRecord.providerData || [])
            .map((p) => p.providerId)
            .filter(Boolean);
        } catch (_) {
          // Gunakan klaim token terverifikasi jika pemanggilan getUser gagal
        }
      }

      if (providerIds.length === 0) {
        const tokenIdentities = req.firebaseUser?.firebase?.identities || {};
        const fromIdentities = Object.keys(tokenIdentities);
        const signInProvider = req.firebaseUser?.firebase?.sign_in_provider;
        const allowedKnownProviders = ['password', 'google.com'];
        const clientReported = (body.linkedProviders || []).filter((p) =>
          allowedKnownProviders.includes(p)
        );
        providerIds = [
          ...fromIdentities,
          ...(signInProvider && signInProvider !== 'custom'
            ? [signInProvider]
            : []),
          ...clientReported,
        ];
      }

      const uniqueProviders = Array.from(new Set(providerIds.filter(Boolean)));
      const providersCsv =
        uniqueProviders.length > 0 ? uniqueProviders.join(',') : 'password';

      if (!email) {
        throw new ApiError(
          400,
          'Akun Firebase tidak memiliki alamat email yang valid.',
          'EMAIL_REQUIRED'
        );
      }

      if (!displayName) {
        displayName = email.split('@')[0];
      }

      const [existingRows] = await pool.execute(
        'SELECT * FROM users WHERE firebase_uid = ? LIMIT 1',
        [uid]
      );

      if (existingRows.length === 0) {
        const [emailRows] = await pool.execute(
          'SELECT * FROM users WHERE email = ? LIMIT 1',
          [email]
        );

        if (emailRows.length > 0) {
          await pool.execute(
            `UPDATE users
             SET firebase_uid = ?,
                 foto = COALESCE(?, foto),
                 auth_providers = ?
             WHERE id = ?`,
            [uid, photoUrl, providersCsv, emailRows[0].id]
          );
        } else {
          await pool.execute(
            `INSERT INTO users
               (firebase_uid, nama, email, foto, nomor_telepon, latar_belakang, auth_providers, role, status_akun, points)
             VALUES (?, ?, ?, ?, ?, ?, ?, 'user', 'aktif', 0)`,
            [
              uid,
              displayName.slice(0, 100),
              email,
              photoUrl,
              body.nomorTelepon || null,
              body.latarBelakang || 'umum',
              providersCsv,
            ]
          );
        }
      } else {
        const current = existingRows[0];
        if (current.status_akun !== 'aktif') {
          throw new ApiError(
            403,
            'Akun Anda telah dinonaktifkan oleh Administrator.',
            'ACCOUNT_DEACTIVATED'
          );
        }

        await pool.execute(
          `UPDATE users
           SET nama = COALESCE(?, nama),
               foto = COALESCE(?, foto),
               nomor_telepon = COALESCE(?, nomor_telepon),
               latar_belakang = COALESCE(?, latar_belakang),
               auth_providers = ?
           WHERE id = ?`,
          [
            body.nama ? body.nama.slice(0, 100) : null,
            photoUrl,
            body.nomorTelepon !== undefined ? body.nomorTelepon : null,
            body.latarBelakang || null,
            providersCsv,
            current.id,
          ]
        );
      }

      const [finalRows] = await pool.execute(
        'SELECT * FROM users WHERE firebase_uid = ? LIMIT 1',
        [uid]
      );

      return res.status(200).json({
        success: true,
        message: 'Sinkronisasi akun berhasil.',
        data: formatUserResponse(finalRows[0]),
      });
    } catch (error) {
      return next(error);
    }
  }
);

/**
 * GET /api/profile
 * Mengambil profil lengkap, role, provider yang tertaut, dan saldo poin user saat ini.
 */
router.get('/profile', requireAuth, async (req, res) => {
  return res.status(200).json({
    success: true,
    data: formatUserResponse(req.dbUser),
  });
});

const updateProfileSchema = z.object({
  nama: z.string().trim().min(2, 'Nama minimal 2 karakter').max(100),
  nomorTelepon: z.string().trim().max(25).nullable().optional(),
  latarBelakang: z.enum(['nelayan', 'pelaku_wisata', 'pelajar', 'umum']),
});

/**
 * PUT /api/profile
 * Memperbarui nama, nomor telepon, dan latar belakang user di MySQL.
 */
router.put('/profile', requireAuth, async (req, res, next) => {
  try {
    const body = updateProfileSchema.parse(req.body);
    await pool.execute(
      `UPDATE users
       SET nama = ?, nomor_telepon = ?, latar_belakang = ?
       WHERE id = ?`,
      [
        body.nama,
        body.nomorTelepon || null,
        body.latarBelakang,
        req.dbUser.id,
      ]
    );

    const [rows] = await pool.execute('SELECT * FROM users WHERE id = ? LIMIT 1', [
      req.dbUser.id,
    ]);

    return res.status(200).json({
      success: true,
      message: 'Profil berhasil diperbarui.',
      data: formatUserResponse(rows[0]),
    });
  } catch (error) {
    return next(error);
  }
});

module.exports = router;
