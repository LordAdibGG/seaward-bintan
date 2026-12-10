const express = require('express');
const { z } = require('zod');
const { pool } = require('../config/db');
const {
  admin,
  initFirebaseAdmin,
  hasServiceAccountCredential,
} = require('../config/firebase');
const { requireAuth, requireAdmin } = require('../middlewares/authMiddleware');
const {
  adjustPointsByAdmin,
  getUserPointHistory,
} = require('../services/pointService');
const {
  approveWithdrawal,
  rejectWithdrawal,
  markWithdrawalPaid,
  listAdminWithdrawals,
  getAdminWithdrawalDetail,
} = require('../services/withdrawalService');
const {
  getAppSettings,
  updateAppSettings,
} = require('../services/settingsService');
const { syncFirebaseUsersToMysql } = require('../services/userSyncService');
const ApiError = require('../utils/apiError');

const router = express.Router();

// Seluruh endpoint /api/admin/* WAJIB terautentikasi DAN ber-role 'admin' di MySQL
router.use('/admin', requireAuth, requireAdmin);

/**
 * GET /api/admin/stats
 * Ringkasan Dashboard Admin:
 * - total user
 * - total poin beredar (akumulasi saldo poin seluruh user saat ini)
 * - total poin sudah ditukar (berstatus 'paid') + nilai Rupiah-nya
 * - jumlah penarikan berstatus 'pending' & 'approved'
 */
router.get('/admin/stats', async (_req, res, next) => {
  try {
    const [[userStats]] = await pool.query(
      `SELECT
         COUNT(*) AS total_users,
         COALESCE(SUM(points), 0) AS total_points_circulating
       FROM users`
    );

    const [[wdStats]] = await pool.query(
      `SELECT
         COALESCE(SUM(CASE WHEN status = 'paid' THEN points_used ELSE 0 END), 0) AS total_points_redeemed,
         COALESCE(SUM(CASE WHEN status = 'paid' THEN amount_rupiah ELSE 0 END), 0) AS total_rupiah_paid,
         COALESCE(SUM(CASE WHEN status = 'pending' THEN 1 ELSE 0 END), 0) AS pending_withdrawals_count,
         COALESCE(SUM(CASE WHEN status = 'approved' THEN 1 ELSE 0 END), 0) AS approved_withdrawals_count
       FROM withdrawals`
    );

    return res.status(200).json({
      success: true,
      data: {
        totalUsers: Number(userStats.total_users || 0),
        totalPointsCirculating: Number(userStats.total_points_circulating || 0),
        totalPointsRedeemed: Number(wdStats.total_points_redeemed || 0),
        totalRupiahPaid: Number.parseFloat(wdStats.total_rupiah_paid || 0),
        pendingWithdrawalsCount: Number(wdStats.pending_withdrawals_count || 0),
        approvedWithdrawalsCount: Number(wdStats.approved_withdrawals_count || 0),
      },
    });
  } catch (error) {
    return next(error);
  }
});

const syncUsersBodySchema = z.object({
  users: z
    .array(
      z.object({
        firebaseUid: z.string().trim().min(1).max(128),
        email: z.string().trim().email().max(191),
        nama: z.string().trim().max(100).optional(),
        foto: z.string().nullable().optional(),
        nomorTelepon: z.string().nullable().optional(),
        latarBelakang: z.string().optional(),
        authProviders: z.union([z.array(z.string()), z.string()]).optional(),
        statusAkun: z.string().optional(),
        role: z.string().optional(),
      })
    )
    .max(2000)
    .optional()
    .default([]),
});

/**
 * POST /api/admin/users/sync-firebase
 * Menarik seluruh akun pengguna lama dari Firebase Auth (jika serviceAccountKey.json ada)
 * dan/atau batch dokumen Firestore 'Pengguna' dari aplikasi Admin ke tabel `users` MySQL.
 */
router.post('/admin/users/sync-firebase', async (req, res, next) => {
  try {
    const body = syncUsersBodySchema.parse(req.body || {});
    const result = await syncFirebaseUsersToMysql(body.users);

    return res.status(200).json({
      success: true,
      message:
        result.totalProcessed > 0
          ? `Sinkronisasi berhasil: ${result.insertedCount} pengguna baru ditambahkan, ${result.updatedCount} diperbarui.`
          : 'Tidak ada data pengguna baru yang diterima untuk disinkronkan.',
      data: result,
    });
  } catch (error) {
    return next(error);
  }
});

/**
 * GET /api/admin/users
 * Daftar seluruh user dengan search (nama/email), filter (role, status), & pagination.
 */
router.get('/admin/users', async (req, res, next) => {
  try {
    const safeLimit = Math.min(Math.max(Number(req.query.limit) || 20, 1), 100);
    const safePage = Math.max(Number(req.query.page) || 1, 1);
    const offset = (safePage - 1) * safeLimit;

    const conditions = [];
    const params = [];

    if (req.query.search && req.query.search.trim().length > 0) {
      const q = `%${req.query.search.trim()}%`;
      conditions.push('(nama LIKE ? OR email LIKE ?)');
      params.push(q, q);
    }

    if (req.query.role && ['user', 'admin'].includes(req.query.role)) {
      conditions.push('role = ?');
      params.push(req.query.role);
    }

    if (req.query.status && ['aktif', 'nonaktif'].includes(req.query.status)) {
      conditions.push('status_akun = ?');
      params.push(req.query.status);
    }

    const whereClause =
      conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    const [countRows] = await pool.execute(
      `SELECT COUNT(*) AS total FROM users ${whereClause}`,
      params
    );
    const total = Number(countRows[0]?.total || 0);

    const [rows] = await pool.query(
      `SELECT id, firebase_uid, nama, email, foto, nomor_telepon, latar_belakang,
              auth_providers, role, status_akun, points, created_at, updated_at
       FROM users
       ${whereClause}
       ORDER BY created_at DESC, id DESC
       LIMIT ? OFFSET ?`,
      [...params, safeLimit, offset]
    );

    return res.status(200).json({
      success: true,
      data: rows.map((u) => ({
        id: Number(u.id),
        firebaseUid: u.firebase_uid,
        nama: u.nama,
        email: u.email,
        foto: u.foto || null,
        nomorTelepon: u.nomor_telepon || null,
        latarBelakang: u.latar_belakang,
        authProviders: (u.auth_providers || 'password').split(',').filter(Boolean),
        role: u.role,
        statusAkun: u.status_akun,
        points: Number(u.points),
        createdAt: u.created_at,
        updatedAt: u.updated_at,
      })),
      pagination: {
        page: safePage,
        limit: safeLimit,
        total,
        totalPages: Math.ceil(total / safeLimit) || 1,
      },
    });
  } catch (error) {
    return next(error);
  }
});

/**
 * GET /api/admin/users/:id
 * Detail satu user beserta riwayat mutasi poin terbarunya.
 */
router.get('/admin/users/:id', async (req, res, next) => {
  try {
    const userId = Number.parseInt(req.params.id, 10);
    if (!Number.isFinite(userId) || userId <= 0) {
      throw new ApiError(400, 'ID pengguna tidak valid.', 'INVALID_USER_ID');
    }

    const [rows] = await pool.execute('SELECT * FROM users WHERE id = ? LIMIT 1', [
      userId,
    ]);
    if (rows.length === 0) {
      throw new ApiError(404, 'Pengguna tidak ditemukan.', 'USER_NOT_FOUND');
    }

    const u = rows[0];
    const history = await getUserPointHistory({
      userId,
      page: req.query.page || 1,
      limit: req.query.limit || 30,
    });

    return res.status(200).json({
      success: true,
      data: {
        user: {
          id: Number(u.id),
          firebaseUid: u.firebase_uid,
          nama: u.nama,
          email: u.email,
          foto: u.foto || null,
          nomorTelepon: u.nomor_telepon || null,
          latarBelakang: u.latar_belakang,
          authProviders: (u.auth_providers || 'password').split(',').filter(Boolean),
          role: u.role,
          statusAkun: u.status_akun,
          points: Number(u.points),
          createdAt: u.created_at,
          updatedAt: u.updated_at,
        },
        transactions: history.items,
        pagination: history.pagination,
      },
    });
  } catch (error) {
    return next(error);
  }
});

const adjustPointsSchema = z.object({
  amount: z
    .number({ invalid_type_error: 'Jumlah poin harus berupa angka' })
    .int('Jumlah poin harus bilangan bulat')
    .refine((v) => v !== 0, 'Jumlah perubahan poin tidak boleh 0'),
  reason: z
    .string()
    .trim()
    .min(5, 'Alasan perubahan poin wajib diisi minimal 5 karakter')
    .max(255),
});

/**
 * POST /api/admin/users/:id/points
 * Admin menambah (amount positif) atau mengurangi (amount negatif) poin user.
 * Wajib menyertakan alasan (`reason`) dan tercatat append-only di `point_transactions`.
 */
router.post('/admin/users/:id/points', async (req, res, next) => {
  try {
    const targetUserId = Number.parseInt(req.params.id, 10);
    if (!Number.isFinite(targetUserId) || targetUserId <= 0) {
      throw new ApiError(400, 'ID pengguna tidak valid.', 'INVALID_USER_ID');
    }

    const body = adjustPointsSchema.parse(req.body);
    const result = await adjustPointsByAdmin({
      targetUserId,
      amount: body.amount,
      reason: body.reason,
      adminId: req.dbUser.id,
    });

    return res.status(200).json({
      success: true,
      message:
        body.amount > 0
          ? `Berhasil menambahkan +${body.amount} poin.`
          : `Berhasil mengurangi ${Math.abs(body.amount)} poin.`,
      data: result,
    });
  } catch (error) {
    return next(error);
  }
});

const updateStatusSchema = z.object({
  statusAkun: z.enum(['aktif', 'nonaktif']),
});

/**
 * PUT /api/admin/users/:id/status
 * Mengaktifkan atau menonaktifkan akun user di MySQL (Admin tidak dapat menonaktifkan dirinya sendiri).
 */
router.put('/admin/users/:id/status', async (req, res, next) => {
  try {
    const targetUserId = Number.parseInt(req.params.id, 10);
    if (!Number.isFinite(targetUserId) || targetUserId <= 0) {
      throw new ApiError(400, 'ID pengguna tidak valid.', 'INVALID_USER_ID');
    }

    if (targetUserId === Number(req.dbUser.id)) {
      throw new ApiError(
        400,
        'Anda tidak dapat menonaktifkan akun Administrator Anda sendiri.',
        'CANNOT_DISABLE_SELF'
      );
    }

    const body = updateStatusSchema.parse(req.body);
    const [rows] = await pool.execute(
      'SELECT id, firebase_uid, role FROM users WHERE id = ? LIMIT 1',
      [targetUserId]
    );

    if (rows.length === 0) {
      throw new ApiError(404, 'Pengguna tidak ditemukan.', 'USER_NOT_FOUND');
    }

    await pool.execute('UPDATE users SET status_akun = ? WHERE id = ?', [
      body.statusAkun,
      targetUserId,
    ]);

    // Sinkronkan status_akun ke Firestore Pengguna + disable/revoke Firebase Auth
    const targetFirebaseUid = rows[0].firebase_uid;
    if (targetFirebaseUid && hasServiceAccountCredential()) {
      try {
        initFirebaseAdmin();
        await admin
          .firestore()
          .collection('Pengguna')
          .doc(targetFirebaseUid)
          .set({ status_akun: body.statusAkun }, { merge: true });
        await admin.auth().updateUser(targetFirebaseUid, {
          disabled: body.statusAkun !== 'aktif',
        });
        if (body.statusAkun !== 'aktif') {
          await admin.auth().revokeRefreshTokens(targetFirebaseUid);
        }
      } catch (syncErr) {
        console.warn(
          '[AdminStatusSync] Gagal menyinkronkan status ke Firebase:',
          syncErr.message
        );
      }
    }

    return res.status(200).json({
      success: true,
      message: `Status akun berhasil diubah menjadi ${body.statusAkun}.`,
      data: { id: targetUserId, statusAkun: body.statusAkun },
    });
  } catch (error) {
    return next(error);
  }
});

/**
 * GET /api/admin/withdrawals
 * Daftar pengajuan penarikan dengan filter status, search, & pagination (nomor tujuan penuh terlihat).
 */
router.get('/admin/withdrawals', async (req, res, next) => {
  try {
    const result = await listAdminWithdrawals({
      status: req.query.status,
      search: req.query.search,
      page: req.query.page,
      limit: req.query.limit,
    });

    return res.status(200).json({
      success: true,
      data: result.items,
      pagination: result.pagination,
    });
  } catch (error) {
    return next(error);
  }
});

/**
 * GET /api/admin/withdrawals/:id
 * Detail lengkap satu pengajuan penarikan untuk Admin.
 */
router.get('/admin/withdrawals/:id', async (req, res, next) => {
  try {
    const withdrawalId = Number.parseInt(req.params.id, 10);
    if (!Number.isFinite(withdrawalId) || withdrawalId <= 0) {
      throw new ApiError(400, 'ID penarikan tidak valid.', 'INVALID_ID');
    }

    const detail = await getAdminWithdrawalDetail(withdrawalId);
    return res.status(200).json({
      success: true,
      data: detail,
    });
  } catch (error) {
    return next(error);
  }
});

/**
 * POST /api/admin/withdrawals/:id/approve
 * Menyetujui pengajuan penarikan ('pending' -> 'approved').
 */
router.post('/admin/withdrawals/:id/approve', async (req, res, next) => {
  try {
    const withdrawalId = Number.parseInt(req.params.id, 10);
    if (!Number.isFinite(withdrawalId) || withdrawalId <= 0) {
      throw new ApiError(400, 'ID penarikan tidak valid.', 'INVALID_ID');
    }

    const updated = await approveWithdrawal({
      withdrawalId,
      adminId: req.dbUser.id,
    });

    return res.status(200).json({
      success: true,
      message: 'Pengajuan penarikan berhasil disetujui. Silakan lakukan pencairan dana.',
      data: updated,
    });
  } catch (error) {
    return next(error);
  }
});

const rejectSchema = z.object({
  reason: z
    .string()
    .trim()
    .min(5, 'Alasan penolakan wajib diisi minimal 5 karakter')
    .max(255),
});

/**
 * POST /api/admin/withdrawals/:id/reject
 * Menolak pengajuan penarikan & mengembalikan poin user secara otomatis ('withdraw_refund').
 */
router.post('/admin/withdrawals/:id/reject', async (req, res, next) => {
  try {
    const withdrawalId = Number.parseInt(req.params.id, 10);
    if (!Number.isFinite(withdrawalId) || withdrawalId <= 0) {
      throw new ApiError(400, 'ID penarikan tidak valid.', 'INVALID_ID');
    }

    const body = rejectSchema.parse(req.body);
    const updated = await rejectWithdrawal({
      withdrawalId,
      adminId: req.dbUser.id,
      reason: body.reason,
    });

    return res.status(200).json({
      success: true,
      message: 'Pengajuan penarikan ditolak dan saldo poin pengguna telah dikembalikan otomatis.',
      data: updated,
    });
  } catch (error) {
    return next(error);
  }
});

const markPaidSchema = z.object({
  paymentReference: z
    .string()
    .trim()
    .max(120)
    .optional()
    .default(''),
});

/**
 * POST /api/admin/withdrawals/:id/paid
 * Menandai penarikan sudah dibayar ('approved' -> 'paid') beserta nomor referensi bukti transfer.
 */
router.post('/admin/withdrawals/:id/paid', async (req, res, next) => {
  try {
    const withdrawalId = Number.parseInt(req.params.id, 10);
    if (!Number.isFinite(withdrawalId) || withdrawalId <= 0) {
      throw new ApiError(400, 'ID penarikan tidak valid.', 'INVALID_ID');
    }

    const body = markPaidSchema.parse(req.body);
    const updated = await markWithdrawalPaid({
      withdrawalId,
      adminId: req.dbUser.id,
      paymentReference: body.paymentReference,
    });

    return res.status(200).json({
      success: true,
      message: 'Penarikan berhasil ditandai Sudah Dibayar (Paid).',
      data: updated,
    });
  } catch (error) {
    return next(error);
  }
});

/**
 * GET /api/admin/settings
 * Mengambil konfigurasi nilai tukar poin, minimal tarik, & metode aktif.
 */
router.get('/admin/settings', async (_req, res, next) => {
  try {
    const settings = await getAppSettings();
    return res.status(200).json({
      success: true,
      data: settings,
    });
  } catch (error) {
    return next(error);
  }
});

const updateSettingsSchema = z.object({
  pointToIdrRate: z
    .number()
    .positive('Nilai tukar poin ke Rupiah harus lebih dari 0')
    .max(1000000),
  minWithdrawPoints: z
    .number()
    .int()
    .min(1, 'Minimal poin penarikan harus >= 1')
    .max(10000000),
  maxPendingWithdrawals: z
    .number()
    .int()
    .min(1)
    .max(20)
    .default(2),
  activePaymentMethods: z
    .array(z.enum(['DANA', 'GOPAY', 'OVO', 'SHOPEEPAY', 'BANK_TRANSFER']))
    .min(1, 'Minimal 1 metode pembayaran harus aktif'),
});

/**
 * PUT /api/admin/settings
 * Memperbarui konfigurasi sistem penukaran poin.
 */
router.put('/admin/settings', async (req, res, next) => {
  try {
    const body = updateSettingsSchema.parse(req.body);
    const updated = await updateAppSettings({
      pointToIdrRate: body.pointToIdrRate,
      minWithdrawPoints: body.minWithdrawPoints,
      maxPendingWithdrawals: body.maxPendingWithdrawals,
      activePaymentMethods: body.activePaymentMethods,
      adminId: req.dbUser.id,
    });

    return res.status(200).json({
      success: true,
      message: 'Pengaturan penukaran poin berhasil disimpan.',
      data: updated,
    });
  } catch (error) {
    return next(error);
  }
});

module.exports = router;
