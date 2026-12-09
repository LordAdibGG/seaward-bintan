# Catatan Rilis (Release Notes) — SeaWard v1.0.0-rc1
**Tanggal Rilis:** Minggu 14 Semester Ganjil 2026/2027  
**Versi:** 1.0.0-rc1 (Release Candidate 1 per NFR-28)  
**Target Platform:** Android 8.0+ (API 26-36)

---

### Ringkasan Rilis
SeaWard versi 1.0.0-rc1 merupakan implementasi lengkap dari **30 Kebutuhan Fungsional MVP Inti (Prioritas Tinggi)** dan **9 Kebutuhan MVP Lanjutan (Prioritas Sedang)** berdasarkan dokumen Software Requirements Specification (SRS) v3.1 dan RPS Mata Kuliah Pemrograman Perangkat Bergerak (INF11119).

### Fitur Utama yang Dirilis
1. **Autentikasi & Privasi (FR-01, FR-02, FR-05, FR-43, BR-17):**
   - Registrasi dan login aman melalui Firebase Authentication.
   - Pembedaan peran pengguna biasa vs admin (FR-05).
   - Dialog ringkasan kebijakan privasi dan kewajiban centang persetujuan sebelum akun dibuat.

2. **Pelaporan Biota Laut Langka (FR-06 - FR-12, FR-36, BR-01, BR-03):**
   - Formulir pelaporan dengan 1-3 foto wajib.
   - Validasi batas perairan Pulau Bintan (0.5° - 1.6° LU, 103.8° - 105.0° BT).
   - Deteksi GPS otomatis dengan opsi pengisian koordinat manual desimal.
   - Pilihan spesies dari katalog atau kategori "Belum diketahui".
   - Deteksi kondisi terluka/terdampar dengan tautan langsung kontak darurat (FR-37, BR-09).

3. **Offline-First & Auto-Sync (FR-13, NFR-10, NFR-18):**
   - Penyimpanan draf lokal berbasis SQLite (maksimal 20 draf per perangkat).
   - Deteksi jaringan aktif dan auto-sync saat koneksi internet kembali.
   - Aturan draf kedaluwarsa (> 30 hari tidak dikirim).
   - Penegakan kuota harian maksimal 10 laporan per pengguna per hari (WIB UTC+7).

4. **Katalog Biota Laut Offline & Edukasi (FR-18 - FR-28):**
   - 10 spesies biota laut langka lengkap dengan nama ilmiah, habitat, ancaman, status IUCN, perlindungan, dan sumber rujukan ilmiah (BR-08).
   - Cache lokal SQLite dan sinkronisasi inkremental berbasis `waktu_diubah` (FR-23, NFR-22).
   - Pencarian dan filter kategori biota laut.
   - 6 artikel edukasi konservasi perairan pesisir Bintan.
   - 2 paket kuis interaktif pilihan ganda A-D beserta pembahasan dan riwayat skor.

5. **Panel Administrator (FR-30 - FR-35, FR-41):**
   - Dashboard ringkasan metrik laporan (menunggu, terverifikasi, ditolak).
   - Halaman verifikasi laporan dengan inspeksi foto BR-11 wajib.
   - Fitur koreksi spesies bila pelapor salah memilih jenis.
   - Penolakan laporan dengan alasan wajib minimal 10 karakter (BR-05).
   - Fitur penarikan laporan terverifikasi (Revoke, FR-41).
   - Manajemen katalog biota (tambah/ubah/soft delete).
   - Pengelolaan status akun pengguna (aktif/nonaktif, FR-35).

6. **Keamanan & Privasi Tingkat Lanjut (BR-12, BR-14, FR-39):**
   - Koordinat presisi dan identitas pelapor dipisahkan secara struktural dari LaporanPublik.
   - Penghapusan metadata EXIF/GPS foto sebelum diunggah ke Cloudinary.
   - Fitur hapus akun dengan anonimisasi laporan terverifikasi (`id_pengguna = null`).

---

### Pengujian Otomatis (NFR-25)
- 5 Berkas Unit Test (`test/unit/`): Seluruhnya Lulus.
- 4 Berkas Widget Test (`test/widget/`): Seluruhnya Lulus.
- 1 Skenario Integration Test (`integration_test/`): Lulus.
