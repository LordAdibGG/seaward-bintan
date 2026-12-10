const express = require('express');
const { z } = require('zod');
const { requireAuth } = require('../middlewares/authMiddleware');
const { getAppSettings } = require('../services/settingsService');
const {
  claimActivityPoints,
  getUserPointHistory,
} = require('../services/pointService');

const router = express.Router();

/**
 * GET /api/points/summary
 * Mengembalikan saldo poin saat ini, estimasi nilai Rupiah, minimal poin penarikan,
 * nilai tukar, dan metode pembayaran yang aktif.
 */
router.get('/points/summary', requireAuth, async (req, res, next) => {
  try {
    const settings = await getAppSettings();
    const points = Number(req.dbUser.points);
    const estimatedRupiah = Number((points * settings.pointToIdrRate).toFixed(2));

    return res.status(200).json({
      success: true,
      data: {
        points,
        estimatedRupiah,
        pointToIdrRate: settings.pointToIdrRate,
        minWithdrawPoints: settings.minWithdrawPoints,
        maxPendingWithdrawals: settings.maxPendingWithdrawals,
        activePaymentMethods: settings.activePaymentMethods,
      },
    });
  } catch (error) {
    return next(error);
  }
});

/**
 * GET /api/points/history
 * Mengembalikan daftar riwayat mutasi poin user (pagination).
 */
router.get('/points/history', requireAuth, async (req, res, next) => {
  try {
    const result = await getUserPointHistory({
      userId: req.dbUser.id,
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

const {
  admin,
  initFirebaseAdmin,
  hasServiceAccountCredential,
} = require('../config/firebase');
const ApiError = require('../utils/apiError');

const REWARD_TABLE = Object.freeze({
  report_submit: 10,
  report_verified: 30,
  quiz_reward: 20,
});

const claimSchema = z.object({
  type: z.enum(['report_submit', 'report_verified', 'quiz_reward']),
  amount: z.number().int().min(1).max(500).optional(),
  reason: z.string().trim().min(5).max(255).optional(),
  referenceId: z.string().trim().min(2).max(100),
});

async function verifyActivityAgainstFirestore({
  type,
  referenceId,
  firebaseUid,
}) {
  initFirebaseAdmin();
  if (!hasServiceAccountCredential()) {
    throw new ApiError(
      503,
      'Verifikasi poin sisi server membutuhkan Firebase Service Account.',
      'SERVICE_ACCOUNT_REQUIRED'
    );
  }

  const db = admin.firestore();

  if (type === 'quiz_reward') {
    const match = /^quiz_lvl_([1-9]|10)$/.exec(referenceId);
    if (!match) {
      throw new ApiError(
        400,
        'Format referenceId kuis tidak valid (harus quiz_lvl_1 s.d. quiz_lvl_10).',
        'INVALID_QUIZ_REF'
      );
    }

    const levelNum = Number.parseInt(match[1], 10);
    const quizDocId = `quiz_lvl_${String(levelNum).padStart(2, '0')}`;

    // Cek bukti kelulusan pada HasilKuis ATAU ProgresKuis milik user di Firestore
    const [historySnap, progressDoc] = await Promise.all([
      db
        .collection('HasilKuis')
        .where('id_pengguna', '==', firebaseUid)
        .where('id_kuis', '==', quizDocId)
        .get(),
      db.collection('ProgresKuis').doc(`${firebaseUid}_lvl_${levelNum}`).get(),
    ]);

    const passedInHistory = historySnap.docs.some((doc) => {
      const d = doc.data() || {};
      const score = Number(d.skor || 0);
      const total = Number(d.total_soal || 10);
      return total > 0 && score * 100 >= total * 70;
    });

    const progData = progressDoc.exists ? progressDoc.data() || {} : null;
    const passedInProgress =
      progData !== null &&
      progData.id_pengguna === firebaseUid &&
      (progData.apakah_selesai === true ||
        Number(progData.skor_tertinggi || 0) >= 7);

    if (!passedInHistory && !passedInProgress) {
      throw new ApiError(
        403,
        `Bukti kelulusan Kuis Level ${levelNum} belum ditemukan di server.`,
        'QUIZ_NOT_PASSED'
      );
    }

    return {
      amount: REWARD_TABLE.quiz_reward,
      reason: `Menyelesaikan Kuis Level ${levelNum}`,
    };
  }

  if (type === 'report_submit' || type === 'report_verified') {
    const reportId = referenceId
      .replace(/^rpt_(submit|verified)_/, '')
      .replace(/^rpt_/, '')
      .trim();

    if (!reportId) {
      throw new ApiError(
        400,
        'ID laporan wajib disertakan pada referenceId.',
        'INVALID_REPORT_REF'
      );
    }

    const reportDoc = await db.collection('LaporanBiota').doc(reportId).get();
    if (!reportDoc.exists) {
      throw new ApiError(
        404,
        'Laporan biota tidak ditemukan di Firestore.',
        'REPORT_NOT_FOUND'
      );
    }

    const reportData = reportDoc.data() || {};
    if (reportData.id_pengguna !== firebaseUid) {
      throw new ApiError(
        403,
        'Laporan tersebut bukan milik akun Anda.',
        'FORBIDDEN_REPORT'
      );
    }

    if (
      type === 'report_verified' &&
      reportData.status_verifikasi !== 'terverifikasi'
    ) {
      throw new ApiError(
        403,
        'Laporan belum berstatus terverifikasi oleh Admin.',
        'REPORT_NOT_VERIFIED'
      );
    }

    return {
      amount: REWARD_TABLE[type],
      reason:
        type === 'report_verified'
          ? `Laporan Biota #${reportId.slice(0, 8)} Diverifikasi Admin`
          : `Mengirim Laporan Temuan Biota #${reportId.slice(0, 8)}`,
    };
  }

  throw new ApiError(
    400,
    'Tipe klaim aktivitas poin tidak didukung.',
    'INVALID_CLAIM_TYPE'
  );
}

/**
 * POST /api/points/claim-activity
 * Memverifikasi bukti aktivitas di Firestore dan mencatat perolehan poin dengan
 * tarif tetap sisi server secara idempoten di MySQL.
 */
router.post('/points/claim-activity', requireAuth, async (req, res, next) => {
  try {
    const body = claimSchema.parse(req.body);
    const verified = await verifyActivityAgainstFirestore({
      type: body.type,
      referenceId: body.referenceId,
      firebaseUid: req.firebaseUser.uid,
    });

    const result = await claimActivityPoints({
      userId: req.dbUser.id,
      amount: verified.amount,
      type: body.type,
      reason: body.reason || verified.reason,
      referenceId: body.referenceId,
    });

    return res.status(200).json({
      success: true,
      message: result.alreadyClaimed
        ? 'Poin untuk aktivitas ini sudah tercatat sebelumnya.'
        : `Selamat! +${result.amountAdded} poin berhasil ditambahkan.`,
      data: result,
    });
  } catch (error) {
    return next(error);
  }
});

module.exports = router;
