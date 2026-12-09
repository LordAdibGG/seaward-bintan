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

const claimSchema = z.object({
  type: z.enum([
    'report_submit',
    'report_verified',
    'quiz_reward',
    'badge_bonus',
  ]),
  amount: z.number().int().min(1).max(500),
  reason: z.string().trim().min(5).max(255),
  referenceId: z.string().trim().min(2).max(100),
});

/**
 * POST /api/points/claim-activity
 * Mencatat perolehan poin dari aktivitas aplikasi SeaWard (pengiriman laporan,
 * laporan diverifikasi, penyelesaian level kuis, lencana) secara idempoten di MySQL.
 */
router.post('/points/claim-activity', requireAuth, async (req, res, next) => {
  try {
    const body = claimSchema.parse(req.body);
    const result = await claimActivityPoints({
      userId: req.dbUser.id,
      amount: body.amount,
      type: body.type,
      reason: body.reason,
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
