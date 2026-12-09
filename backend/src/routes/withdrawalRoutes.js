const express = require('express');
const { z } = require('zod');
const { requireAuth } = require('../middlewares/authMiddleware');
const { withdrawalLimiter } = require('../middlewares/rateLimiters');
const {
  createWithdrawalRequest,
  listUserWithdrawals,
} = require('../services/withdrawalService');

const router = express.Router();

const createWithdrawalSchema = z
  .object({
    pointsUsed: z
      .number({ invalid_type_error: 'Jumlah poin harus berupa angka' })
      .int('Jumlah poin harus bilangan bulat')
      .positive('Jumlah poin harus lebih dari 0'),
    method: z.enum(['DANA', 'GOPAY', 'OVO', 'SHOPEEPAY', 'BANK_TRANSFER']),
    bankName: z.string().trim().max(60).nullable().optional(),
    accountNumber: z
      .string()
      .trim()
      .regex(
        /^[0-9]{8,25}$/,
        'Nomor e-wallet / rekening harus berupa 8 hingga 25 digit angka'
      ),
    accountHolderName: z
      .string()
      .trim()
      .min(3, 'Nama pemilik akun/rekening minimal 3 karakter')
      .max(100),
  })
  .superRefine((val, ctx) => {
    if (val.method === 'BANK_TRANSFER') {
      if (!val.bankName || val.bankName.trim().length < 2) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          path: ['bankName'],
          message: 'Nama bank wajib diisi untuk metode Transfer Bank.',
        });
      }
    } else {
      if (!/^08[0-9]{7,13}$/.test(val.accountNumber)) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          path: ['accountNumber'],
          message:
            'Nomor e-wallet (DANA/GoPay/OVO/ShopeePay) harus diawali 08 dan terdiri dari 9–15 digit angka.',
        });
      }
    }
  });

/**
 * POST /api/withdrawals
 * User mengajukan penarikan poin menjadi saldo e-wallet / rekening bank.
 * Dilindungi rate-limiter & transaksi MySQL `SELECT ... FOR UPDATE`.
 */
router.post(
  '/withdrawals',
  requireAuth,
  withdrawalLimiter,
  async (req, res, next) => {
    try {
      const body = createWithdrawalSchema.parse(req.body);
      const result = await createWithdrawalRequest({
        userId: req.dbUser.id,
        pointsUsed: body.pointsUsed,
        method: body.method,
        bankName: body.bankName,
        accountNumber: body.accountNumber,
        accountHolderName: body.accountHolderName,
      });

      return res.status(201).json({
        success: true,
        message:
          'Pengajuan penarikan berhasil dibuat. Poin telah ditahan sementara menunggu verifikasi Admin.',
        data: result,
      });
    } catch (error) {
      return next(error);
    }
  }
);

/**
 * GET /api/withdrawals/my
 * Riwayat penarikan milik user yang sedang login (nomor tujuan otomatis di-mask).
 */
router.get('/withdrawals/my', requireAuth, async (req, res, next) => {
  try {
    const result = await listUserWithdrawals({
      userId: req.dbUser.id,
      status: req.query.status,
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

module.exports = router;
