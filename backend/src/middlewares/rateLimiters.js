const rateLimit = require('express-rate-limit');

const globalLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 menit
  max: 300,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    code: 'RATE_LIMIT_EXCEEDED',
    message: 'Terlalu banyak permintaan ke server. Silakan coba lagi beberapa saat.',
  },
});

const authSyncLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 menit
  max: 40,
  standardHeaders: true,
  legacyHeaders: false,
  message: {
    success: false,
    code: 'AUTH_RATE_LIMIT',
    message: 'Terlalu banyak percobaan autentikasi. Tunggu 15 menit.',
  },
});

const withdrawalLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 menit
  max: 5,
  standardHeaders: true,
  legacyHeaders: false,
  keyGenerator: (req) => {
    if (req.dbUser && req.dbUser.id) {
      return `wd_user_${req.dbUser.id}`;
    }
    return req.ip;
  },
  message: {
    success: false,
    code: 'WITHDRAWAL_RATE_LIMIT',
    message: 'Terlalu sering mengajukan penarikan. Maksimal 5 percobaan per 15 menit.',
  },
});

module.exports = {
  globalLimiter,
  authSyncLimiter,
  withdrawalLimiter,
};
