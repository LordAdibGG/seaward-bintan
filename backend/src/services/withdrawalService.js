const { pool, withTransaction } = require('../config/db');
const { getAppSettings } = require('./settingsService');
const payoutService = require('./payoutService');
const {
  notifyWithdrawalCreated,
  notifyWithdrawalApproved,
  notifyWithdrawalPaid,
  notifyWithdrawalRejected,
} = require('./notificationPushService');
const { maskAccountNumber } = require('../utils/masking');
const ApiError = require('../utils/apiError');

function formatWithdrawalRow(row, { isAdminView = false } = {}) {
  const masked = maskAccountNumber(row.account_number);
  return {
    id: Number(row.id),
    userId: Number(row.user_id),
    userName: row.user_nama || undefined,
    userEmail: row.user_email || undefined,
    pointsUsed: Number(row.points_used),
    exchangeRateSnapshot: Number.parseFloat(row.exchange_rate_snapshot),
    amountRupiah: Number.parseFloat(row.amount_rupiah),
    method: row.method,
    bankName: row.bank_name || null,
    accountNumber: isAdminView ? row.account_number : masked,
    maskedAccountNumber: masked,
    accountHolderName: row.account_holder_name,
    status: row.status,
    rejectionReason: row.rejection_reason || null,
    paymentReference: row.payment_reference || null,
    payoutProvider: row.payout_provider || 'MANUAL',
    processedByAdminId: row.processed_by_admin_id
      ? Number(row.processed_by_admin_id)
      : null,
    processedByAdminName: row.admin_nama || null,
    approvedAt: row.approved_at || null,
    rejectedAt: row.rejected_at || null,
    paidAt: row.paid_at || null,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

/**
 * User mengajukan penarikan poin:
 * 1. Lock baris user dengan `SELECT ... FOR UPDATE` (anti double-spend / race condition).
 * 2. Cek batas penarikan aktif (pending/approved) per user.
 * 3. Validasi metode pembayaran aktif, minimal poin penarikan, & kecukupan saldo.
 * 4. Potong/tahan saldo poin user langsung & catat di `point_transactions` ('withdraw_hold').
 * 5. Buat baris `withdrawals` berstatus 'pending'.
 */
async function createWithdrawalRequest({
  userId,
  pointsUsed,
  method,
  bankName,
  accountNumber,
  accountHolderName,
}) {
  const txResult = await withTransaction(async (conn) => {
    const [userRows] = await conn.execute(
      'SELECT id, firebase_uid, points, status_akun FROM users WHERE id = ? FOR UPDATE',
      [userId]
    );

    if (userRows.length === 0) {
      throw new ApiError(404, 'Pengguna tidak ditemukan.', 'USER_NOT_FOUND');
    }

    const user = userRows[0];
    if (user.status_akun !== 'aktif') {
      throw new ApiError(403, 'Akun tidak aktif.', 'ACCOUNT_DEACTIVATED');
    }

    const settings = await getAppSettings(conn);

    if (!settings.activePaymentMethods.includes(method)) {
      throw new ApiError(
        400,
        `Metode pembayaran ${method} sedang tidak aktif.`,
        'PAYMENT_METHOD_INACTIVE'
      );
    }

    if (pointsUsed < settings.minWithdrawPoints) {
      throw new ApiError(
        400,
        `Minimal penarikan adalah ${settings.minWithdrawPoints} poin.`,
        'BELOW_MIN_WITHDRAW'
      );
    }

    const currentPoints = Number(user.points);
    if (currentPoints < pointsUsed) {
      throw new ApiError(
        400,
        `Saldo poin tidak mencukupi. Saldo Anda saat ini: ${currentPoints} poin.`,
        'INSUFFICIENT_POINTS'
      );
    }

    const [pendingCountRows] = await conn.execute(
      `SELECT COUNT(*) AS active_count
       FROM withdrawals
       WHERE user_id = ? AND status IN ('pending', 'approved')`,
      [userId]
    );
    const activeCount = Number(pendingCountRows[0]?.active_count || 0);
    if (activeCount >= settings.maxPendingWithdrawals) {
      throw new ApiError(
        429,
        `Anda masih memiliki ${activeCount} pengajuan penarikan yang sedang diproses (maksimal ${settings.maxPendingWithdrawals} antrean aktif). Tunggu hingga pengajuan sebelumnya selesai.`,
        'MAX_PENDING_WITHDRAWALS_REACHED'
      );
    }

    const rate = settings.pointToIdrRate;
    const amountRupiah = (pointsUsed * rate).toFixed(2);
    const newBalance = currentPoints - pointsUsed;

    await conn.execute('UPDATE users SET points = ? WHERE id = ?', [
      newBalance,
      userId,
    ]);

    const cleanBankName =
      method === 'BANK_TRANSFER' ? (bankName || '').trim().toUpperCase() : null;

    const [wdInsert] = await conn.execute(
      `INSERT INTO withdrawals
         (user_id, points_used, exchange_rate_snapshot, amount_rupiah,
          method, bank_name, account_number, account_holder_name, status)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'pending')`,
      [
        userId,
        pointsUsed,
        rate.toFixed(2),
        amountRupiah,
        method,
        cleanBankName,
        accountNumber.trim(),
        accountHolderName.trim(),
      ]
    );

    const withdrawalId = wdInsert.insertId;

    await conn.execute(
      `INSERT INTO point_transactions
         (user_id, amount, type, reason, reference_id, admin_id, balance_after)
       VALUES (?, ?, 'withdraw_hold', ?, ?, NULL, ?)`,
      [
        userId,
        -pointsUsed,
        `Penahanan saldo pengajuan penarikan #${withdrawalId} (${method === 'BANK_TRANSFER' ? cleanBankName : method})`,
        `wd_hold_${withdrawalId}`,
        newBalance,
      ]
    );

    const [createdRows] = await conn.execute(
      'SELECT * FROM withdrawals WHERE id = ? LIMIT 1',
      [withdrawalId]
    );

    return {
      withdrawal: formatWithdrawalRow(createdRows[0], { isAdminView: false }),
      remainingPoints: newBalance,
      firebaseUid: user.firebase_uid,
    };
  });

  await notifyWithdrawalCreated({
    firebaseUid: txResult.firebaseUid,
    withdrawal: txResult.withdrawal,
  });

  return {
    withdrawal: txResult.withdrawal,
    remainingPoints: txResult.remainingPoints,
  };
}

/**
 * Admin menyetujui penarikan ('pending' -> 'approved').
 */
async function approveWithdrawal({ withdrawalId, adminId }) {
  const txResult = await withTransaction(async (conn) => {
    const [rows] = await conn.execute(
      'SELECT * FROM withdrawals WHERE id = ? FOR UPDATE',
      [withdrawalId]
    );

    if (rows.length === 0) {
      throw new ApiError(
        404,
        'Data pengajuan penarikan tidak ditemukan.',
        'WITHDRAWAL_NOT_FOUND'
      );
    }

    const wd = rows[0];
    if (wd.status !== 'pending') {
      throw new ApiError(
        400,
        `Pengajuan berstatus "${wd.status}" tidak dapat disetujui ulang.`,
        'INVALID_STATUS_TRANSITION'
      );
    }

    await conn.execute(
      `UPDATE withdrawals
       SET status = 'approved',
           processed_by_admin_id = ?,
           approved_at = NOW()
       WHERE id = ?`,
      [adminId, withdrawalId]
    );

    const [updatedRows] = await conn.execute(
      `SELECT w.*, u.nama AS user_nama, u.email AS user_email, u.firebase_uid AS user_firebase_uid, a.nama AS admin_nama
       FROM withdrawals w
       JOIN users u ON w.user_id = u.id
       LEFT JOIN users a ON w.processed_by_admin_id = a.id
       WHERE w.id = ? LIMIT 1`,
      [withdrawalId]
    );

    return {
      withdrawal: formatWithdrawalRow(updatedRows[0], { isAdminView: true }),
      firebaseUid: updatedRows[0].user_firebase_uid,
    };
  });

  await notifyWithdrawalApproved({
    firebaseUid: txResult.firebaseUid,
    withdrawal: txResult.withdrawal,
  });

  return txResult.withdrawal;
}

/**
 * Admin menolak penarikan ('pending' atau 'approved' -> 'rejected').
 * Poin yang sebelumnya ditahan DIKEMBALIKAN OTOMATIS ke saldo user
 * menggunakan transaksi MySQL + row lock, dan dicatat sebagai 'withdraw_refund'.
 */
async function rejectWithdrawal({ withdrawalId, adminId, reason }) {
  const cleanReason = (reason || '').trim();
  if (cleanReason.length < 5) {
    throw new ApiError(
      400,
      'Alasan penolakan wajib diisi minimal 5 karakter.',
      'REASON_REQUIRED'
    );
  }

  const txResult = await withTransaction(async (conn) => {
    const [wdRows] = await conn.execute(
      'SELECT * FROM withdrawals WHERE id = ? FOR UPDATE',
      [withdrawalId]
    );

    if (wdRows.length === 0) {
      throw new ApiError(
        404,
        'Data pengajuan penarikan tidak ditemukan.',
        'WITHDRAWAL_NOT_FOUND'
      );
    }

    const wd = wdRows[0];
    if (wd.status !== 'pending' && wd.status !== 'approved') {
      throw new ApiError(
        400,
        `Pengajuan berstatus "${wd.status}" tidak dapat ditolak.`,
        'INVALID_STATUS_TRANSITION'
      );
    }

    // Lock baris user untuk mengembalikan poin dengan aman
    const [userRows] = await conn.execute(
      'SELECT id, points FROM users WHERE id = ? FOR UPDATE',
      [wd.user_id]
    );

    if (userRows.length === 0) {
      throw new ApiError(404, 'Data pengguna pemilik penarikan tidak ditemukan.', 'USER_NOT_FOUND');
    }

    const currentPoints = Number(userRows[0].points);
    const refundPoints = Number(wd.points_used);
    const refundedBalance = currentPoints + refundPoints;

    await conn.execute('UPDATE users SET points = ? WHERE id = ?', [
      refundedBalance,
      wd.user_id,
    ]);

    await conn.execute(
      `UPDATE withdrawals
       SET status = 'rejected',
           rejection_reason = ?,
           processed_by_admin_id = ?,
           rejected_at = NOW()
       WHERE id = ?`,
      [cleanReason, adminId, withdrawalId]
    );

    await conn.execute(
      `INSERT INTO point_transactions
         (user_id, amount, type, reason, reference_id, admin_id, balance_after)
       VALUES (?, ?, 'withdraw_refund', ?, ?, ?, ?)`,
      [
        wd.user_id,
        refundPoints,
        `Pengembalian poin penarikan #${withdrawalId} ditolak: ${cleanReason}`,
        `wd_refund_${withdrawalId}`,
        adminId,
        refundedBalance,
      ]
    );

    const [updatedRows] = await conn.execute(
      `SELECT w.*, u.nama AS user_nama, u.email AS user_email, u.firebase_uid AS user_firebase_uid, a.nama AS admin_nama
       FROM withdrawals w
       JOIN users u ON w.user_id = u.id
       LEFT JOIN users a ON w.processed_by_admin_id = a.id
       WHERE w.id = ? LIMIT 1`,
      [withdrawalId]
    );

    return {
      withdrawal: formatWithdrawalRow(updatedRows[0], { isAdminView: true }),
      firebaseUid: updatedRows[0].user_firebase_uid,
    };
  });

  await notifyWithdrawalRejected({
    firebaseUid: txResult.firebaseUid,
    withdrawal: txResult.withdrawal,
  });

  return txResult.withdrawal;
}

/**
 * Admin menandai penarikan sudah dibayar ('approved' -> 'paid')
 * melalui PayoutService (SANDBOX / MANUAL / XENDIT / MIDTRANS_IRIS / FLIP).
 *
 * Panggilan HTTP gateway eksternal dijalankan DI LUAR transaksi lock MySQL
 * agar tidak mengunci pool database apabila gateway lambat / timeout.
 */
async function markWithdrawalPaid({ withdrawalId, adminId, paymentReference }) {
  // Tahap 1: Validasi status saat ini secara cepat tanpa menahan lock selama HTTP call
  const [wdRows] = await pool.execute(
    'SELECT * FROM withdrawals WHERE id = ? LIMIT 1',
    [withdrawalId]
  );

  if (wdRows.length === 0) {
    throw new ApiError(
      404,
      'Data pengajuan penarikan tidak ditemukan.',
      'WITHDRAWAL_NOT_FOUND'
    );
  }

  const wdSnapshot = wdRows[0];
  if (wdSnapshot.status !== 'approved') {
    throw new ApiError(
      400,
      wdSnapshot.status === 'pending'
        ? 'Setujui (Approve) pengajuan ini terlebih dahulu sebelum menandai Sudah Dibayar.'
        : `Pengajuan berstatus "${wdSnapshot.status}" tidak dapat ditandai Sudah Dibayar.`,
      'MUST_BE_APPROVED_FIRST'
    );
  }

  // Tahap 2: Eksekusi payout di luar lock database (dengan idempotency-key per withdrawalId)
  const payoutResult = await payoutService.executePayout({
    withdrawal: wdSnapshot,
    manualReference: paymentReference,
  });

  // Tahap 3: Kunci baris & finalisasi status 'paid' secara atomik di MySQL
  const txResult = await withTransaction(async (conn) => {
    const [lockedRows] = await conn.execute(
      'SELECT * FROM withdrawals WHERE id = ? FOR UPDATE',
      [withdrawalId]
    );

    if (lockedRows.length === 0) {
      throw new ApiError(
        404,
        'Data pengajuan penarikan tidak ditemukan.',
        'WITHDRAWAL_NOT_FOUND'
      );
    }

    if (lockedRows[0].status !== 'approved') {
      throw new ApiError(
        409,
        `Status penarikan berubah menjadi "${lockedRows[0].status}" sebelum finalisasi pembayaran.`,
        'CONCURRENT_STATUS_CONFLICT'
      );
    }

    await conn.execute(
      `UPDATE withdrawals
       SET status = 'paid',
           payment_reference = ?,
           payout_provider = ?,
           processed_by_admin_id = ?,
           paid_at = ?
       WHERE id = ?`,
      [
        payoutResult.paymentReference,
        payoutResult.provider,
        adminId,
        payoutResult.paidAt,
        withdrawalId,
      ]
    );

    const [updatedRows] = await conn.execute(
      `SELECT w.*, u.nama AS user_nama, u.email AS user_email, u.firebase_uid AS user_firebase_uid, a.nama AS admin_nama
       FROM withdrawals w
       JOIN users u ON w.user_id = u.id
       LEFT JOIN users a ON w.processed_by_admin_id = a.id
       WHERE w.id = ? LIMIT 1`,
      [withdrawalId]
    );

    return {
      withdrawal: formatWithdrawalRow(updatedRows[0], { isAdminView: true }),
      firebaseUid: updatedRows[0].user_firebase_uid,
    };
  });

  await notifyWithdrawalPaid({
    firebaseUid: txResult.firebaseUid,
    withdrawal: txResult.withdrawal,
  });

  return txResult.withdrawal;
}

async function listUserWithdrawals({ userId, status, page = 1, limit = 20 }) {
  const safeLimit = Math.min(Math.max(Number(limit) || 20, 1), 100);
  const safePage = Math.max(Number(page) || 1, 1);
  const offset = (safePage - 1) * safeLimit;

  const params = [userId];
  let whereClause = 'WHERE w.user_id = ?';

  if (status && ['pending', 'approved', 'rejected', 'paid'].includes(status)) {
    whereClause += ' AND w.status = ?';
    params.push(status);
  }

  const [countRows] = await pool.execute(
    `SELECT COUNT(*) AS total FROM withdrawals w ${whereClause}`,
    params
  );
  const total = Number(countRows[0]?.total || 0);

  const [rows] = await pool.query(
    `SELECT w.*, a.nama AS admin_nama
     FROM withdrawals w
     LEFT JOIN users a ON w.processed_by_admin_id = a.id
     ${whereClause}
     ORDER BY w.created_at DESC, w.id DESC
     LIMIT ? OFFSET ?`,
    [...params, safeLimit, offset]
  );

  return {
    items: rows.map((r) => formatWithdrawalRow(r, { isAdminView: false })),
    pagination: {
      page: safePage,
      limit: safeLimit,
      total,
      totalPages: Math.ceil(total / safeLimit) || 1,
    },
  };
}

async function listAdminWithdrawals({
  status,
  search,
  page = 1,
  limit = 20,
}) {
  const safeLimit = Math.min(Math.max(Number(limit) || 20, 1), 100);
  const safePage = Math.max(Number(page) || 1, 1);
  const offset = (safePage - 1) * safeLimit;

  const conditions = [];
  const params = [];

  if (status && ['pending', 'approved', 'rejected', 'paid'].includes(status)) {
    conditions.push('w.status = ?');
    params.push(status);
  }

  if (search && search.trim().length > 0) {
    const q = `%${search.trim()}%`;
    conditions.push(
      '(u.nama LIKE ? OR u.email LIKE ? OR w.account_holder_name LIKE ? OR w.account_number LIKE ?)'
    );
    params.push(q, q, q, q);
  }

  const whereClause =
    conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

  const [countRows] = await pool.execute(
    `SELECT COUNT(*) AS total
     FROM withdrawals w
     JOIN users u ON w.user_id = u.id
     ${whereClause}`,
    params
  );
  const total = Number(countRows[0]?.total || 0);

  const [rows] = await pool.query(
    `SELECT w.*, u.nama AS user_nama, u.email AS user_email, a.nama AS admin_nama
     FROM withdrawals w
     JOIN users u ON w.user_id = u.id
     LEFT JOIN users a ON w.processed_by_admin_id = a.id
     ${whereClause}
     ORDER BY
       CASE w.status WHEN 'pending' THEN 0 WHEN 'approved' THEN 1 ELSE 2 END ASC,
       w.created_at DESC
     LIMIT ? OFFSET ?`,
    [...params, safeLimit, offset]
  );

  return {
    items: rows.map((r) => formatWithdrawalRow(r, { isAdminView: true })),
    pagination: {
      page: safePage,
      limit: safeLimit,
      total,
      totalPages: Math.ceil(total / safeLimit) || 1,
    },
  };
}

async function getAdminWithdrawalDetail(withdrawalId) {
  const [rows] = await pool.execute(
    `SELECT w.*, u.nama AS user_nama, u.email AS user_email, u.points AS user_current_points,
            a.nama AS admin_nama
     FROM withdrawals w
     JOIN users u ON w.user_id = u.id
     LEFT JOIN users a ON w.processed_by_admin_id = a.id
     WHERE w.id = ?
     LIMIT 1`,
    [withdrawalId]
  );

  if (rows.length === 0) {
    throw new ApiError(
      404,
      'Data penarikan tidak ditemukan.',
      'WITHDRAWAL_NOT_FOUND'
    );
  }

  return {
    ...formatWithdrawalRow(rows[0], { isAdminView: true }),
    userCurrentPoints: Number(rows[0].user_current_points),
  };
}

module.exports = {
  createWithdrawalRequest,
  approveWithdrawal,
  rejectWithdrawal,
  markWithdrawalPaid,
  listUserWithdrawals,
  listAdminWithdrawals,
  getAdminWithdrawalDetail,
};
