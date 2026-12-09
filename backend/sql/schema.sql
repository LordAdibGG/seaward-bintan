-- ============================================================================
-- SEAWARD POIN, USER, ADMIN & PENARIKAN DANA — MYSQL / MARIADB SCHEMA (LARAGON)
-- Engine: InnoDB | Charset: utf8mb4 | Tipe Uang: DECIMAL(15,2) | Poin: BIGINT
-- ============================================================================

-- 1. Buat Database (Jalankan di HeidiSQL Laragon sebagai root saat setup awal)
CREATE DATABASE IF NOT EXISTS seaward_poin
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

-- 2. Buat User Database Khusus Aplikasi (JANGAN pakai root di aplikasi Node.js)
-- Sesuaikan password dengan nilai DB_PASSWORD di file backend/.env
CREATE USER IF NOT EXISTS 'seaward_app'@'localhost' IDENTIFIED BY 'GantiPasswordKuatSeaWard2026!';
CREATE USER IF NOT EXISTS 'seaward_app'@'127.0.0.1' IDENTIFIED BY 'GantiPasswordKuatSeaWard2026!';
GRANT SELECT, INSERT, UPDATE, DELETE ON seaward_poin.* TO 'seaward_app'@'localhost';
GRANT SELECT, INSERT, UPDATE, DELETE ON seaward_poin.* TO 'seaward_app'@'127.0.0.1';
FLUSH PRIVILEGES;

USE seaward_poin;

-- ============================================================================
-- TABEL 1: users
-- Menyimpan profil pengguna hasil sinkronisasi Firebase Auth, role, & saldo poin
-- ============================================================================
CREATE TABLE IF NOT EXISTS users (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  firebase_uid VARCHAR(128) NOT NULL,
  nama VARCHAR(100) NOT NULL,
  email VARCHAR(191) NOT NULL,
  foto TEXT NULL,
  nomor_telepon VARCHAR(25) NULL,
  latar_belakang ENUM('nelayan', 'pelaku_wisata', 'pelajar', 'umum') NOT NULL DEFAULT 'umum',
  auth_providers VARCHAR(120) NOT NULL DEFAULT 'password',
  role ENUM('user', 'admin') NOT NULL DEFAULT 'user',
  status_akun ENUM('aktif', 'nonaktif') NOT NULL DEFAULT 'aktif',
  points BIGINT NOT NULL DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_users_firebase_uid (firebase_uid),
  UNIQUE KEY uk_users_email (email),
  KEY idx_users_role (role),
  KEY idx_users_status (status_akun),
  KEY idx_users_nama (nama),
  KEY idx_users_created_at (created_at),
  CONSTRAINT chk_users_points_non_negative CHECK (points >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- TABEL 2: settings
-- Menyimpan parameter sistem: nilai tukar poin ke Rupiah, minimal tarik,
-- batas antrean penarikan, dan daftar metode pembayaran aktif
-- ============================================================================
CREATE TABLE IF NOT EXISTS settings (
  setting_key VARCHAR(64) NOT NULL,
  setting_value TEXT NOT NULL,
  description VARCHAR(255) NULL,
  updated_by_admin_id BIGINT UNSIGNED NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (setting_key),
  KEY idx_settings_updated_by (updated_by_admin_id),
  CONSTRAINT fk_settings_admin
    FOREIGN KEY (updated_by_admin_id) REFERENCES users (id)
    ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- TABEL 3: withdrawals
-- Menyimpan pengajuan penarikan poin ke e-wallet / rekening bank
-- Menggunakan BIGINT untuk poin dan DECIMAL(15,2) untuk nilai Rupiah
-- ============================================================================
CREATE TABLE IF NOT EXISTS withdrawals (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  points_used BIGINT NOT NULL,
  exchange_rate_snapshot DECIMAL(15, 2) NOT NULL,
  amount_rupiah DECIMAL(15, 2) NOT NULL,
  method ENUM('DANA', 'GOPAY', 'OVO', 'SHOPEEPAY', 'BANK_TRANSFER') NOT NULL,
  bank_name VARCHAR(60) NULL,
  account_number VARCHAR(50) NOT NULL,
  account_holder_name VARCHAR(100) NOT NULL,
  status ENUM('pending', 'approved', 'rejected', 'paid') NOT NULL DEFAULT 'pending',
  rejection_reason VARCHAR(255) NULL,
  payment_reference VARCHAR(120) NULL,
  payout_provider VARCHAR(40) NOT NULL DEFAULT 'MANUAL',
  processed_by_admin_id BIGINT UNSIGNED NULL,
  approved_at DATETIME NULL,
  rejected_at DATETIME NULL,
  paid_at DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_wd_user_status (user_id, status),
  KEY idx_wd_status_created (status, created_at),
  KEY idx_wd_processed_by (processed_by_admin_id),
  CONSTRAINT fk_wd_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_wd_admin
    FOREIGN KEY (processed_by_admin_id) REFERENCES users (id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT chk_wd_points_positive CHECK (points_used > 0),
  CONSTRAINT chk_wd_rupiah_positive CHECK (amount_rupiah > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- TABEL 4: point_transactions (APPEND-ONLY LEDGER)
-- Mencatat seluruh mutasi poin (reward laporan/kuis, tambah/kurang admin,
-- penahanan saldo penarikan, dan pengembalian saldo penarikan ditolak).
-- TIDAK ADA endpoint UPDATE atau DELETE pada tabel ini demi audit trail penuh.
-- ============================================================================
CREATE TABLE IF NOT EXISTS point_transactions (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  amount BIGINT NOT NULL,
  type ENUM(
    'report_submit',
    'report_verified',
    'quiz_reward',
    'badge_bonus',
    'admin_add',
    'admin_deduct',
    'withdraw_hold',
    'withdraw_refund'
  ) NOT NULL,
  reason VARCHAR(255) NOT NULL,
  reference_id VARCHAR(100) NULL,
  admin_id BIGINT UNSIGNED NULL,
  balance_after BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  UNIQUE KEY uk_pt_idempotent_ref (user_id, type, reference_id),
  KEY idx_pt_user_created (user_id, created_at),
  KEY idx_pt_type_created (type, created_at),
  KEY idx_pt_admin_id (admin_id),
  CONSTRAINT fk_pt_user
    FOREIGN KEY (user_id) REFERENCES users (id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_pt_admin
    FOREIGN KEY (admin_id) REFERENCES users (id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT chk_pt_amount_non_zero CHECK (amount <> 0),
  CONSTRAINT chk_pt_balance_non_negative CHECK (balance_after >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- DATA AWAL (SEED) PENGATURAN SISTEM (settings)
-- ============================================================================
INSERT INTO settings (setting_key, setting_value, description) VALUES
  ('point_to_idr_rate', '100.00', 'Nilai tukar 1 poin dalam Rupiah (contoh: 100.00 berarti 1 poin = Rp 100)'),
  ('min_withdraw_points', '100', 'Jumlah minimal poin untuk mengajukan penarikan (contoh: 100 poin = Rp 10.000)'),
  ('max_pending_withdrawals', '2', 'Batas maksimal penarikan berstatus pending/approved per pengguna dalam waktu bersamaan'),
  ('active_payment_methods', '["DANA","GOPAY","OVO","SHOPEEPAY","BANK_TRANSFER"]', 'Daftar metode penarikan dana yang aktif dalam format JSON array')
ON DUPLICATE KEY UPDATE
  description = VALUES(description);

-- ============================================================================
-- PANDUAN MEMBUAT ADMIN PERTAMA SECARA AMAN (JALANKAN SETELAH USER LOGIN SEKALI)
-- Ganti email di bawah dengan email akun Firebase yang ingin dijadikan Admin:
-- UPDATE users SET role = 'admin' WHERE email = 'admin@seaward.id';
-- ============================================================================
