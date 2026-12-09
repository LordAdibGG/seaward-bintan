# Panduan Konfigurasi Cloudinary — SeaWard

SeaWard menggunakan Cloudinary melalui REST API (HTTP) sebagai media penyimpanan foto bukti laporan penemuan biota laut (SRS v3.1 Bagian 2.5).

---

## 1. Mendaftar Akun Cloudinary
1. Buat akun gratis di [Cloudinary](https://cloudinary.com/).
2. Catat **Cloud Name** Anda dari dashboard (misal: `drxyz1234`).

---

## 2. Membuat Unsigned Upload Preset (Keamanan Ketat NFR-06, R17)
Karena aplikasi mobile tidak boleh menyimpan API Secret (NFR-28), kita menggunakan **Unsigned Upload Preset** dengan pembatasan ketat di sisi server Cloudinary:

1. Buka **Settings (ikon gerigi) > Upload**.
2. Gulir ke bawah ke bagian **Upload presets**, klik **Add upload preset**.
3. Atur parameter sebagai berikut:
   - **Upload preset name**: `seaward_unsigned_preset` (atau nama pilihan Anda)
   - **Signing Mode**: Pilih **Unsigned**
   - **Folder**: Ketik `seaward_reports`
   - **Allowed formats**: Masukkan `jpg, png, jpeg` (hanya izinkan format gambar)
   - **Max file size**: Atur maksimal `1100000` bytes (sekitar 1.1 MB setelah kompresi Flutter)
   - **Unique filename**: Centang **True**
   - **Overwrite**: Pastikan **False** (melarang menimpa berkas)
   - **Return delete token**: Centang **True** / Aktif (Dibutuhkan untuk menghapus unggahan jika batch Firestore gagal, NFR-20).
4. Klik **Save**.

---

## 3. Memasukkan Kredensial ke Aplikasi
Buka file `lib/core/constants/cloudinary_config.dart` dan `lib/core/constants/app_constants.dart`:

```dart
static const String cloudName = 'NAMA_CLOUD_ANDA';
static const String uploadPreset = 'seaward_unsigned_preset';
```

---

## 4. Pembersihan Foto Yatim & Retensi Foto Ditolak (NFR-20, NFR-21, BR-15)
Skrip pembersihan disediakan di `scripts/cleanup_orphaned_photos.js` yang dijalankan di komputer pengembang:
```bash
cd scripts
npm install cloudinary firebase-admin
node cleanup_orphaned_photos.js
```
Skrip ini akan:
1. Menghapus foto dari laporan yang ditolak setelah melewati 30 hari (BR-15).
2. Menghapus rekaman KuotaHarian yang lebih lama dari 7 hari.
3. Mendeteksi dan menghapus berkas foto yatim di folder `seaward_reports` yang tidak memiliki dokumen `FotoLaporan` terkait di Firestore.
