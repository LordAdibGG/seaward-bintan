const { pool } = require('../config/db');

const DEFAULT_SETTINGS = {
  point_to_idr_rate: 100.0,
  min_withdraw_points: 100,
  max_pending_withdrawals: 2,
  active_payment_methods: ['DANA', 'GOPAY', 'OVO', 'SHOPEEPAY', 'BANK_TRANSFER'],
};

function parseSettingsRows(rows) {
  const map = {};
  for (const row of rows) {
    map[row.setting_key] = row.setting_value;
  }

  let activeMethods = DEFAULT_SETTINGS.active_payment_methods;
  if (map.active_payment_methods) {
    try {
      const parsed = JSON.parse(map.active_payment_methods);
      if (Array.isArray(parsed) && parsed.length > 0) {
        activeMethods = parsed;
      }
    } catch (_) {
      activeMethods = DEFAULT_SETTINGS.active_payment_methods;
    }
  }

  const rate = Number.parseFloat(map.point_to_idr_rate);
  const minPoints = Number.parseInt(map.min_withdraw_points, 10);
  const maxPending = Number.parseInt(map.max_pending_withdrawals, 10);

  return {
    pointToIdrRate: Number.isFinite(rate) && rate > 0 ? rate : DEFAULT_SETTINGS.point_to_idr_rate,
    minWithdrawPoints:
      Number.isFinite(minPoints) && minPoints > 0
        ? minPoints
        : DEFAULT_SETTINGS.min_withdraw_points,
    maxPendingWithdrawals:
      Number.isFinite(maxPending) && maxPending > 0
        ? maxPending
        : DEFAULT_SETTINGS.max_pending_withdrawals,
    activePaymentMethods: activeMethods,
  };
}

async function getAppSettings(executor = pool) {
  const [rows] = await executor.execute(
    'SELECT setting_key, setting_value FROM settings'
  );
  return parseSettingsRows(rows);
}

async function updateAppSettings({
  pointToIdrRate,
  minWithdrawPoints,
  maxPendingWithdrawals,
  activePaymentMethods,
  adminId,
}) {
  const entries = [
    [
      'point_to_idr_rate',
      Number(pointToIdrRate).toFixed(2),
      'Nilai tukar 1 poin dalam Rupiah',
    ],
    [
      'min_withdraw_points',
      String(Math.trunc(minWithdrawPoints)),
      'Jumlah minimal poin untuk mengajukan penarikan',
    ],
    [
      'max_pending_withdrawals',
      String(Math.trunc(maxPendingWithdrawals)),
      'Batas maksimal penarikan berstatus pending/approved per pengguna',
    ],
    [
      'active_payment_methods',
      JSON.stringify(activePaymentMethods),
      'Daftar metode penarikan dana yang aktif',
    ],
  ];

  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();
    for (const [key, val, desc] of entries) {
      await connection.execute(
        `INSERT INTO settings (setting_key, setting_value, description, updated_by_admin_id)
         VALUES (?, ?, ?, ?)
         ON DUPLICATE KEY UPDATE
           setting_value = VALUES(setting_value),
           description = VALUES(description),
           updated_by_admin_id = VALUES(updated_by_admin_id)`,
        [key, val, desc, adminId]
      );
    }
    await connection.commit();
  } catch (error) {
    await connection.rollback();
    throw error;
  } finally {
    connection.release();
  }

  return getAppSettings(pool);
}

module.exports = {
  getAppSettings,
  updateAppSettings,
};
