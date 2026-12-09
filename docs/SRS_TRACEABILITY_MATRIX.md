# Matriks Keterlacakan Kebutuhan (SRS Traceability Matrix)
## SeaWard: Aplikasi Mobile Pelaporan dan Edukasi Biota Laut Langka di Pulau Bintan
**Dokumen Acuan:** SRS SeaWard v3.1 (Final), Oktober 2026 & RPS INF11119

---

### 1. Kebutuhan Fungsional (Functional Requirements)

| ID | Prioritas | Tingkat | Deskripsi Singkat | Use Case | Kasus Uji | File Implementasi Utama |
|---|---|---|---|---|---|---|
| **FR-01** | Tinggi | MVP Inti | Registrasi pengguna + persetujuan privasi | UC-01 | TC-01, TC-02, TC-48, TC-58 | `register_screen.dart`, `auth_service.dart` |
| **FR-02** | Tinggi | MVP Inti | Login dan logout pengguna | UC-02 | TC-03, TC-22 | `login_screen.dart`, `auth_repository.dart` |
| **FR-03** | Sedang | Lanjutan | Reset kata sandi melalui email | UC-03 | TC-03 | `forgot_password_screen.dart`, `auth_service.dart` |
| **FR-04** | Sedang | Lanjutan | Melihat dan mengubah profil pengguna | UC-04 | TC-25 | `profile_screen.dart`, `profile_viewmodel.dart` |
| **FR-05** | Tinggi | MVP Inti | Pembedaan hak akses pengguna umum vs admin | UC-02 | TC-04, TC-40 | `app_router.dart`, `auth_service.dart`, `firestore.rules` |
| **FR-06** | Tinggi | MVP Inti | Pembuatan laporan penemuan biota laut | UC-05 | TC-05, TC-59 | `create_report_screen.dart`, `report_repository.dart` |
| **FR-07** | Tinggi | MVP Inti | Minimal 1 dan maksimal 3 foto per laporan | UC-05 | TC-05, TC-58 | `create_report_screen.dart`, `validators.dart` |
| **FR-08** | Tinggi | MVP Inti | Validasi berkas JPG/PNG dan ukuran <= 10 MB | UC-05 | TC-06 | `image_utils.dart`, `cloudinary_service.dart` |
| **FR-09** | Tinggi | MVP Inti | Kompresi sisi terpanjang 1280px, format JPEG <= 1MB, hapus EXIF | UC-05 | TC-07 | `image_utils.dart` |
| **FR-10** | Tinggi | MVP Inti | Pilihan biota katalog atau 'Belum diketahui' | UC-05 | TC-24 | `create_report_screen.dart`, `report_model.dart` |
| **FR-11** | Tinggi | MVP Inti | Jumlah individu (1-999), kondisi, waktu, catatan | UC-05 | TC-24 | `create_report_screen.dart`, `validators.dart` |
| **FR-12** | Tinggi | MVP Inti | Koordinat otomatis GPS + ubah manual desimal | UC-05 | TC-08 | `location_service.dart`, `create_report_screen.dart` |
| **FR-13** | Tinggi | MVP Inti | Draf lokal SQLite (maks 20, auto-sync, retensi 30 hari) | UC-06 | TC-10, TC-52 | `local_database_service.dart`, `draft_sync_service.dart` |
| **FR-14** | Tinggi | MVP Inti | Riwayat laporan pribadi (gabungan draf + server) | UC-07 | TC-23, TC-58, TC-59 | `report_history_screen.dart`, `report_history_viewmodel.dart` |
| **FR-15** | Tinggi | MVP Inti | Menghapus laporan draf, menunggu, atau ditolak | UC-07 | TC-23, TC-47 | `report_history_screen.dart`, `report_repository.dart` |
| **FR-16** | Tinggi | MVP Inti | Daftar dan detail publik dari LaporanPublik (tanpa identitas pelapor) | UC-08 | TC-12 | `public_reports_screen.dart`, `report_model.dart` |
| **FR-17** | Sedang | Lanjutan | Notifikasi in-app & FCM status verifikasi/penolakan | UC-07, UC-12 | TC-53 | `notification_service.dart`, `notification_screen.dart` |
| **FR-18** | Tinggi | MVP Inti | Tampilan kartu biota di katalog (foto, nama lokal & ilmiah) | UC-09 | TC-15 | `catalog_screen.dart`, `biota_card.dart` |
| **FR-19** | Tinggi | MVP Inti | Pencarian biota berdasarkan nama lokal dan ilmiah | UC-09 | TC-15, TC-58 | `catalog_screen.dart`, `catalog_viewmodel.dart` |
| **FR-20** | Sedang | Lanjutan | Filter 6 kelompok biota dan status konservasi IUCN | UC-09 | TC-15 | `catalog_screen.dart`, `catalog_viewmodel.dart` |
| **FR-21** | Tinggi | MVP Inti | Halaman detail lengkap biota (sumber rujukan wajib) | UC-09 | TC-26 | `biota_detail_screen.dart` |
| **FR-22** | Rendah | PL | Menyimpan biota favorit | UC-09 | TC-26 | `favorites_screen.dart`, `biota_repository.dart` |
| **FR-23** | Tinggi | MVP Inti | Cache offline SQLite & sinkronisasi inkremental waktu_diubah | UC-09 | TC-14, TC-55 | `local_database_service.dart`, `biota_repository.dart` |
| **FR-24** | Sedang | Lanjutan | Aksi langsung 'Laporkan jenis ini' dari detail biota | UC-09 | TC-16 | `biota_detail_screen.dart`, `create_report_screen.dart` |
| **FR-25** | Tinggi | MVP Inti | Daftar artikel edukasi per kategori | UC-10 | TC-27 | `article_list_screen.dart` |
| **FR-26** | Tinggi | MVP Inti | Halaman detail artikel edukasi | UC-10 | TC-27 | `article_detail_screen.dart` |
| **FR-27** | Tinggi | MVP Inti | Kuis pilihan ganda A-D, skoring & penjelasan | UC-11 | TC-19 | `quiz_list_screen.dart`, `quiz_play_screen.dart` |
| **FR-28** | Sedang | Lanjutan | Panduan perilaku interaksi saat menjumpai biota | UC-10 | TC-27 | `article_detail_screen.dart` |
| **FR-29** | Rendah | PL | Riwayat skor pengerjaan kuis | UC-11 | TC-19 | `quiz_history_screen.dart`, `quiz_repository.dart` |
| **FR-30** | Tinggi | MVP Inti | Admin melihat daftar laporan masuk + lokasi tepat | UC-12 | TC-13 | `admin_reports_screen.dart`, `admin_verify_screen.dart` |
| **FR-31** | Tinggi | MVP Inti | Admin verifikasi/tolak, koreksi jenis, ceklist BR-11 | UC-12 | TC-13 | `admin_verify_screen.dart`, `admin_viewmodel.dart` |
| **FR-32** | Tinggi | MVP Inti | Admin kelola katalog (tambah, ubah, soft delete) | UC-13 | TC-28, TC-55 | `admin_catalog_screen.dart`, `firestore_service.dart` |
| **FR-33** | Sedang | Lanjutan | Admin kelola artikel dan kuis | UC-13 | TC-29 | `firestore_service.dart` |
| **FR-34** | Rendah | PL | Ringkasan metrik laporan admin | UC-12 | TC-30 | `admin_dashboard_screen.dart` |
| **FR-35** | Tinggi | MVP Inti | Admin menonaktifkan akun penyalahguna | UC-14, UC-02 | TC-22 | `admin_users_screen.dart`, `admin_viewmodel.dart` |
| **FR-36** | Tinggi | MVP Inti | Validasi koordinat perairan Pulau Bintan (0.5-1.6 LU, 103.8-105.0 BT) | UC-05 | TC-09, TC-46, TC-57 | `bbox_validator.dart` |
| **FR-37** | Sedang | Lanjutan | Dialog kontak darurat bila satwa terluka/terdampar | UC-05 | TC-17 | `create_report_screen.dart`, `contact_screen.dart` |
| **FR-38** | Rendah | PL | Admin kelola daftar kontak instansi | UC-13 | TC-31 | `firestore_service.dart` |
| **FR-39** | Tinggi | MVP Inti | Hapus akun: anonimisasi laporan terverifikasi & hapus data pribadi | UC-04 | TC-32, TC-44, TC-47 | `profile_screen.dart`, `auth_repository.dart` |
| **FR-40** | Tinggi | MVP Inti | Pembatasan kuota maksimal 10 laporan per hari (WIB) | UC-05 | TC-18, TC-45, TC-57 | `firestore_service.dart`, `wib_date_utils.dart` |
| **FR-41** | Sedang | Lanjutan | Penarikan laporan terverifikasi (Revoke) + hapus LaporanPublik | UC-12 | TC-49 | `admin_verify_screen.dart`, `report_repository.dart` |
| **FR-42** | Tinggi | MVP Inti | Peta navigasi antarmuka lengkap sesuai peran | - | TC-56 | `app_router.dart`, `main_scaffold_shell.dart` |
| **FR-43** | Tinggi | MVP Inti | Ringkasan kebijakan privasi dan persetujuan eksplisit | UC-01 | TC-48 | `register_screen.dart`, `privacy_policy_screen.dart` |

---

### 2. Aturan Bisnis (Business Rules)

| ID | Aturan Bisnis | Implementasi Teknis | Kasus Uji |
|---|---|---|---|
| **BR-01** | Setiap laporan wajib memiliki minimal 1 foto | `Validators.validatePhotoCount` | TC-05 |
| **BR-02** | Status laporan hanya dapat diubah admin sesuai siklus status | `firestore_service.dart`, `firestore.rules` | TC-13, TC-50 |
| **BR-03** | Koordinat laporan harus di perairan Bintan (0.5-1.6 LU, 103.8-105.0 BT) | `BBoxValidator.isInBintanWaters` | TC-09, TC-46, TC-57 |
| **BR-04** | Area perkiraan disimpan sebagai bilangan bulat `round(coord * 10)` | `GridCalculator.calculateKisiLintang` | TC-12, TC-41, TC-54 |
| **BR-05** | Penolakan laporan wajib disertai alasan minimal 10 karakter | `Validators.validateRejectionReason` | TC-13 |
| **BR-06** | Akun admin hanya dibuat/ditetapkan pengembang lewat Admin SDK | `scripts/admin_claim.js`, `firestore.rules` | TC-40 |
| **BR-07** | Maksimal 10 laporan per pengguna per hari (WIB UTC+7) | `WibDateUtils.getDailyQuotaDocId`, `firestore_service.dart` | TC-18, TC-45, TC-57 |
| **BR-08** | Entri biota status 'terbit' wajib memiliki sumber rujukan | `BiotaRepository`, `firestore.rules` | TC-28 |
| **BR-09** | Tidak menjanjikan penanganan satwa; hanya kontak instansi | `ContactScreen`, `create_report_screen.dart` | TC-17 |
| **BR-10** | Laporan terverifikasi TIDAK dapat dihapus pelapor | `ReportRepository.deleteReport`, `firestore.rules` | TC-23 |
| **BR-11** | Admin memeriksa foto bebas dari wajah/lokasi sebelum verifikasi | `AdminVerifyScreen` checkbox | TC-13 |
| **BR-12** | Identitas pelapor & lokasi tepat tidak ada di LaporanPublik | `PublicReportModel`, `firestore.rules` | TC-12, TC-20 |
| **BR-13** | Laporan ditolak tidak dapat diedit ulang | `firestore.rules` | TC-42 |
| **BR-14** | Anonimisasi laporan terverifikasi saat akun dihapus (`id_pengguna = null`) | `FirestoreService.anonymizeAndCleanUserData` | TC-32, TC-44 |
| **BR-15** | Foto laporan ditolak dibersihkan setelah 30 hari | `scripts/cleanup_orphaned_photos.js` | TC-47 |
| **BR-16** | Penarikan laporan terverifikasi wajib alasan minimal 10 karakter | `AdminVerifyScreen._showRevokeDialog` | TC-49 |
| **BR-17** | Registrasi wajib persetujuan kebijakan privasi | `RegisterScreen._onRegister` | TC-48 |
