const { pool, withTransaction } = require('../config/db');
const ApiError = require('../utils/apiError');

/**
 * Menambah atau mengurangi poin user secara manual oleh Admin.
 * Menggunakan SELECT ... FOR UPDATE di dalam transaksi MySQL untuk mencegah race condition,
 * serta mencatat mutasi secara append-only di tabel `point_transactions`.
 */
async function adjustPointsByAdmin({ targetUserId, amount, reason, adminId }) {
  if (!Number.isInteger(amount) || amount === 0) {
    throw new ApiError(
      400,
      'Jumlah perubahan poin harus berupa bilangan bulat bukan nol.',
      'INVALID_POINT_AMOUNT'
    );
  }

  const cleanReason = (reason || '').trim();
  if (cleanReason.length < 5) {
    throw new ApiError(
      400,
      'Alasan perubahan poin wajib diisi minimal 5 karakter.',
      'REASON_REQUIRED'
    );
  }

  return withTransaction(async (conn) => {
    const [userRows] = await conn.execute(
      'SELECT id, nama, email, points, status_akun FROM users WHERE id = ? FOR UPDATE',
      [targetUserId]
    );

    if (userRows.length === 0) {
      throw new ApiError(404, 'Pengguna tidak ditemukan.', 'USER_NOT_FOUND');
    }

    const targetUser = userRows[0];
    const currentPoints = Number(targetUser.points);
    const newBalance = currentPoints + amount;

    if (newBalance < 0) {
      throw new ApiError(
        400,
        `Pengurangan poin ditolak: saldo user saat ini (${currentPoints} poin) tidak mencukupi untuk dikurangi ${Math.abs(amount)} poin.`,
        'INSUFFICIENT_POINTS'
      );
    }

    await conn.execute('UPDATE users SET points = ? WHERE id = ?', [
      newBalance,
      targetUserId,
    ]);

    const txType = amount > 0 ? 'admin_add' : 'admin_deduct';

    const [insertRes] = await conn.execute(
      `INSERT INTO point_transactions
         (user_id, amount, type, reason, reference_id, admin_id, balance_after)
       VALUES (?, ?, ?, ?, NULL, ?, ?)`,
      [targetUserId, amount, txType, cleanReason, adminId, newBalance]
    );

    return {
      transactionId: insertRes.insertId,
      userId: targetUserId,
      previousPoints: currentPoints,
      amountChanged: amount,
      balanceAfter: newBalance,
      type: txType,
      reason: cleanReason,
    };
  });
}

/**
 * Memberikan reward poin aktivitas konservasi SeaWard (laporan, verifikasi laporan,
 * penyelesaian level kuis, atau lencana) secara idempoten menggunakan `reference_id`.
 * Jika kombinasi (user_id, type, reference_id) sudah pernah diklaim, poin tidak digandakan.
 */
async function claimActivityPoints({
  userId,
  amount,
  type,
  reason,
  referenceId,
}) {
  const allowedTypes = [
    'report_submit',
    'report_verified',
    'quiz_reward',
    'badge_bonus',
  ];
  if (!allowedTypes.includes(type)) {
    throw new ApiError(400, 'Tipe aktivitas poin tidak valid.', 'INVALID_TYPE');
  }
  if (!Number.isInteger(amount) || amount <= 0 || amount > 500) {
    throw new ApiError(400, 'Nilai poin aktivitas tidak valid.', 'INVALID_AMOUNT');
  }
  const cleanRef = (referenceId || '').trim();
  if (!cleanRef) {
    throw new ApiError(
      400,
      'ID referensi aktivitas wajib disertakan untuk mencegah klaim ganda.',
      'REFERENCE_REQUIRED'
    );
  }

  return withTransaction(async (conn) => {
    const [existing] = await conn.execute(
      `SELECT id, balance_after
       FROM point_transactions
       WHERE user_id = ? AND type = ? AND reference_id = ?
       LIMIT 1`,
      [userId, type, cleanRef]
    );

    if (existing.length > 0) {
      const [uRows] = await conn.execute(
        'SELECT points FROM users WHERE id = ? LIMIT 1',
        [userId]
      );
      return {
        alreadyClaimed: true,
        transactionId: existing[0].id,
        amountAdded: 0,
        balanceAfter: uRows[0] ? Number(uRows[0].points) : Number(existing[0].balance_after),
      };
    }

    const [userRows] = await conn.execute(
      'SELECT id, points FROM users WHERE id = ? FOR UPDATE',
      [userId]
    );

    if (userRows.length === 0) {
      throw new ApiError(404, 'Pengguna tidak ditemukan.', 'USER_NOT_FOUND');
    }

    const currentPoints = Number(userRows[0].points);
    const newBalance = currentPoints + amount;

    await conn.execute('UPDATE users SET points = ? WHERE id = ?', [
      newBalance,
      userId,
    ]);

    const [insertRes] = await conn.execute(
      `INSERT INTO point_transactions
         (user_id, amount, type, reason, reference_id, admin_id, balance_after)
       VALUES (?, ?, ?, ?, ?, NULL, ?)`,
      [userId, amount, type, reason.trim(), cleanRef, newBalance]
    );

    return {
      alreadyClaimed: false,
      transactionId: insertRes.insertId,
      amountAdded: amount,
      balanceAfter: newBalance,
    };
  });
}

async function getUserPointHistory({ userId, page = 1, limit = 20 }) {
  const safeLimit = Math.min(Math.max(Number(limit) || 20, 1), 100);
  const safePage = Math.max(Number(page) || 1, 1);
  const offset = (safePage - 1) * safeLimit;

  const [countRows] = await pool.execute(
    'SELECT COUNT(*) AS total FROM point_transactions WHERE user_id = ?',
    [userId]
  );
  const total = Number(countRows[0]?.total || 0);

  const [rows] = await pool.query(
    `SELECT pt.id, pt.user_id, pt.amount, pt.type, pt.reason, pt.reference_id,
            pt.admin_id, u_admin.nama AS admin_nama, pt.balance_after, pt.created_at
     FROM point_transactions pt
     LEFT JOIN users u_admin ON pt.admin_id = u_admin.id
     WHERE pt.user_id = ?
     ORDER BY pt.created_at DESC, pt.id DESC
     LIMIT ? OFFSET ?`,
    [userId, safeLimit, offset]
  );

  return {
    items: rows.map((r) => ({
      id: Number(r.id),
      userId: Number(r.user_id),
      amount: Number(r.amount),
      type: r.type,
      reason: r.reason,
      referenceId: r.reference_id,
      adminId: r.admin_id ? Number(r.admin_id) : null,
      adminName: r.admin_nama || null,
      balanceAfter: Number(r.balance_after),
      createdAt: r.created_at,
    })),
    pagination: {
      page: safePage,
      limit: safeLimit,
      total,
      totalPages: Math.ceil(total / safeLimit) || 1,
    },
  };
}

module.exports = {
  adjustPointsByAdmin,
  claimActivityPoints,
  getUserPointHistory,
};
