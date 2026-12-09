/**
 * Script CLI aman untuk mempromosikan akun user menjadi 'admin' di MySQL Laragon.
 * Cara pakai:
 *   cd backend
 *   npm.cmd run make-admin -- email_admin@domain.com
 */
const { pool } = require('../src/config/db');

async function main() {
  const emailArg = (process.argv[2] || '').trim().toLowerCase();
  if (!emailArg || !emailArg.includes('@')) {
    console.error(
      'Gunakan format: npm.cmd run make-admin -- alamat_email@domain.com'
    );
    process.exit(1);
  }

  try {
    const [rows] = await pool.execute(
      'SELECT id, nama, email, role FROM users WHERE email = ? LIMIT 1',
      [emailArg]
    );

    if (rows.length === 0) {
      console.error(
        `User dengan email "${emailArg}" belum ditemukan di tabel users MySQL.\n` +
          'Silakan login minimal 1 kali melalui aplikasi Flutter terlebih dahulu agar /api/auth/sync membuat baris user-nya.'
      );
      process.exit(1);
    }

    const user = rows[0];
    await pool.execute("UPDATE users SET role = 'admin' WHERE id = ?", [
      user.id,
    ]);

    console.log(
      `[SUKSES] User #${user.id} (${user.nama} - ${user.email}) sekarang ber-role ADMIN!`
    );
    process.exit(0);
  } catch (error) {
    console.error('[GAGAL] Error saat mengubah role admin:', error.message);
    process.exit(1);
  }
}

main();
