# SeaWard: Aplikasi Mobile Pelaporan dan Edukasi Biota Laut Langka di Pulau Bintan

[![Flutter Version](https://img.shields.io/badge/Flutter-3.24+-02569B?logo=flutter)](https://flutter.dev)
[![Dart Version](https://img.shields.io/badge/Dart-3.5+-0175C2?logo=dart)](https://dart.dev)
[![License](https://img.shields.io/badge/License-Academic%20PBL-blue.svg)](LICENSE)
[![Release](https://img.shields.io/badge/Release-1.0.0--rc1-green.svg)](docs/RELEASE_NOTES_v1.0.0-rc1.md)

**Proyek Project-Based Learning (PBL)**  
Mata Kuliah: Pemrograman Perangkat Bergerak (INF11119)  
Program Studi Informatika, Fakultas Teknik dan Teknologi Kemaritiman  
Universitas Maritim Raja Ali Haji (UMRAH), Tahun Akademik 2026/2027  
**Berdasarkan Dokumen:** SRS SeaWard Versi 3.1 (Final), Oktober 2026

---

## 🌊 1. Gambaran Umum Proyek
**SeaWard** adalah aplikasi mobile berbasis Flutter untuk platform Android yang dirancang untuk mendukung pelestarian dan sains warga terkait biota laut langka dan dilindungi di wilayah perairan Pulau Bintan (Kepulauan Riau).

Aplikasi memiliki dua pilar utama:
1. **Pelaporan Biota Laut Langka:** Memungkinkan nelayan, pemandu wisata bahari, dan masyarakat pesisir mendokumentasikan penemuan biota liar (duyung, penyu, hiu paus, pari manta, kima raksasa, dll.) menggunakan bukti foto wajib, koordinat lokasi, dan keterangan kondisi, dengan dukungan **Offline-First** saat melaut tanpa sinyal.
2. **Edukasi & Konservasi:** Menyediakan katalog spesies laut langka yang dilengkapi rujukan ilmiah resmi, artikel ekosistem pesisir Bintan, kuis interaktif berpenilaian otomatis, serta panduan kontak darurat penanganan satwa terdampar atau terluka.

---

## 🛡️ 2. Perlindungan Privasi & Satwa (UU PDP & SRS v3.1)
- **Kerahasiaan Lokasi Presisi (NFR-08, BR-12):** Titik koordinat GPS presisi dan identitas pelapor **TIDAK PERNAH** ditampilkan ke publik. Publik hanya dapat melihat entitas `LaporanPublik` yang memuat koordinat yang telah diburamkan ke kisi area perkiraan (~11 km).
- **Penghapusan Metadata EXIF (FR-09, NFR-15):** Seluruh foto dikompresi (maks 1280px) dan metadata EXIF/GPS dihapus sebelum diunggah ke server Cloudinary.
- **Batasan Kuota Harian (BR-07, FR-40):** Maksimal 10 laporan per pengguna per hari berdasarkan Waktu Indonesia Barat (WIB / UTC+7).
- **Hak Hapus Akun & Anonimisasi (FR-39, BR-14):** Saat pengguna menghapus akun, seluruh data pribadi dihapus, sedangkan laporan terverifikasi tetap dipertahankan untuk data pemantauan sains dengan melepaskan identitas pelapor (`id_pengguna = null`).

---

## 🏗️ 3. Arsitektur Perangkat Lunak (MVVM & Layered)
Kode disusun mengikuti **Layered Architecture & MVVM** dengan pemisahan tanggung jawab yang ketat (NFR-12, NFR-26):

```
lib/
├── main.dart                          # Titik masuk aplikasi & inisialisasi BaaS
├── app.dart                           # MaterialApp.router & konfigurasi tema MD3
├── firebase_options.dart              # Konfigurasi FlutterFire CLI
│
├── core/                              # Pondasi inti aplikasi
│   ├── constants/                     # Konstanta sistem, batasan Bintan, kuota
│   ├── errors/                        # Domain Exception kelas terstruktur
│   ├── providers/                     # Dependency Injection Riverpod
│   ├── router/                        # Navigasi deklaratif go_router (Auth guard & shell)
│   ├── services/                      # SQLite local DB & local notifications
│   ├── theme/                         # Desain visual MD3 nuansa maritim (Biru, Teal, Navy)
│   └── utils/                         # Grid rounding (BR-04), WIB time (BR-07), BBox (BR-03), Image utils
│
├── data/                              # Lapisan Data & Integrasi Eksternal
│   ├── local/                         # SQLite DAO & cache management
│   ├── models/                        # Entitas data (User, Biota, Report, Article, Quiz, dll.)
│   ├── repositories/                  # Single source of truth per domain entity
│   └── services/                      # Firebase Auth, Cloud Firestore, Cloudinary REST, GPS, Connectivity
│
├── viewmodels/                        # Lapisan Presentasi Logika (StateNotifier)
│   ├── auth_viewmodel.dart            # State autentikasi & sesi pengguna
│   ├── home_viewmodel.dart            # Agregasi data beranda & laporan publik
│   ├── report_viewmodel.dart          # Logika form, validasi, GPS, & unggah
│   ├── report_history_viewmodel.dart  # Penggabungan draf SQLite + server
│   ├── catalog_viewmodel.dart         # Pencarian, filter multi-kategori, favorit
│   ├── quiz_viewmodel.dart            # Alur pengerjaan kuis, skoring, & hasil
│   ├── admin_viewmodel.dart           # Verifikasi BR-11, penolakan, penarikan, soft-delete
│   └── profile_viewmodel.dart         # Pengelolaan profil & hapus akun teranonim
│
└── presentation/                      # Lapisan Tampilan Antarmuka (UI Views)
    ├── screens/
    │   ├── auth/                      # Login, Register, Forgot Password, Privacy Policy
    │   ├── dashboard/                 # Beranda responsif pengguna & admin
    │   ├── catalog/                   # Katalog biota laut & detail spesies
    │   ├── report/                    # Form laporan, riwayat saya, detail, laporan publik
    │   ├── education/                 # Daftar artikel per kategori & detail artikel
    │   ├── quiz/                      # Daftar kuis, ruang pengerjaan, & riwayat nilai
    │   ├── contact/                   # Kontak instansi darurat (BKSDA, DKP Kepri, DLH)
    │   ├── notification/              # Notifikasi perubahan status laporan in-app
    │   ├── profile/                   # Profil saya & biota favorit
    │   └── admin/                     # Dashboard admin, verifikasi laporan, katalog, kelola akun
    └── widgets/                       # Reusable widgets (Kartu biota, badge status, navigation shell)
```

---

## 🛠️ 4. Teknologi & Dependensi Utama

| Komponen | Teknologi Terpilih | Catatan SRS v3.1 |
|---|---|---|
| **Framework** | Flutter 3.24+ (Dart 3.5+) | Android 8.0+ (API 26) hingga Target SDK 36 |
| **Desain Antarmuka** | Material Design 3 | Teks min 14sp, kontras min 4.5:1 (NFR-16) |
| **State Management** | Flutter Riverpod 2.6+ | Dependency Injection & StateNotifier |
| **Routing & Navigasi** | go_router 14.6+ | ShellRoute 5 tab navigasi bawah & route guard |
| **Autentikasi** | Firebase Authentication | Email & Password, Custom Claims peran admin |
| **Basis Data Utama** | Cloud Firestore (Spark Plan) | Aturan keamanan berlapis, transaksi atomik batch |
| **Penyimpanan Foto** | Cloudinary REST API (HTTP) | Unsigned upload preset ketat (NFR-06, R17) |
| **Offline Persistence** | SQLite (sqflite) | Cache katalog & antrean maksimal 20 draf |
| **Kapabilitas Perangkat** | Geolocator, ImagePicker, Image | GPS WGS84, kompresi foto 1280px & strip EXIF |

---

## 🚀 5. Panduan Instalasi & Menjalankan Aplikasi

### A. Prasyarat
1. Flutter SDK versi 3.24 ke atas telah terpasang.
2. Android Studio dengan Android SDK API 26-36.
3. Akun Firebase Console & akun Cloudinary.

### B. Langkah Instalasi Dependency
Buka terminal pada direktori proyek:
```bash
cd C:\Users\muham\.gemini\antigravity\scratch\seaward
flutter pub get
```

### C. Menghubungkan Firebase
Ikuti langkah lengkap pada [Panduan Firebase](docs/FIREBASE_SETUP.md):
```bash
flutterfire configure
```
Terapkan aturan keamanan Firestore:
Salin isi `firestore.rules` ke Firebase Console > Firestore Database > Rules, lalu klik **Publish**.

### D. Mengonfigurasi Cloudinary
Ikuti langkah lengkap pada [Panduan Cloudinary](docs/CLOUDINARY_SETUP.md):
Buka file `lib/core/constants/cloudinary_config.dart` dan masukkan Cloud Name serta Upload Preset Anda.

### E. Menjalankan Aplikasi
```bash
flutter run
```

---

## 🧪 6. Pengujian Kualitas (Testing & Quality Engineering)

Sesuai ketentuan RPS dan SRS v3.1 Bagian 6, proyek ini dilengkapi dengan pengujian otomatis:

### Menjalankan Seluruh Unit Test (5 Berkas):
```bash
flutter test test/unit/
```
1. `grid_rounding_test.dart`: Uji pembulatan kisi `round(coord * 10)` dan kasus tepi 1.05/1.0499 (BR-04, TC-54).
2. `wib_time_test.dart`: Uji pergantian hari 00:00 WIB dan format kuota harian (BR-07, TC-57).
3. `bbox_validator_test.dart`: Uji batas perairan Bintan 0.5-1.6 LU dan 103.8-105.0 BT (BR-03, TC-46).
4. `validators_test.dart`: Uji validasi email, password, nama, jumlah individu (1-999), dan alasan penolakan (TC-24).
5. `draft_rules_test.dart`: Uji batasan 20 draf dan aturan draf kedaluwarsa 30 hari (FR-13, TC-52).

### Menjalankan Widget Test (4 Berkas):
```bash
flutter test test/widget/
```
1. `login_widget_test.dart`: Form login, validasi input kosong, dan navigasi (TC-58).
2. `report_form_widget_test.dart`: Form laporan dan penolakan jika tanpa foto bukti (TC-05, TC-58).
3. `catalog_widget_test.dart`: Kolom pencarian dan filter chip kelompok biota (TC-15, TC-58).
4. `report_history_widget_test.dart`: Rendering lencana status laporan (TC-23, TC-58).

### Menjalankan Integration Test:
```bash
flutter test integration_test/app_flow_test.dart
```

### Analisis Statis Kode (Linter):
```bash
flutter analyze
```

---

## 📦 7. Build Release Bertanda Tangan (Signing APK)
Lihat panduan lengkap pada [Panduan Build APK](docs/BUILD_APK_SIGNING_GUIDE.md):
```bash
flutter build apk --release
```
Berkas keluaran berada di: `build/app/outputs/flutter-apk/app-release.apk` (< 60 MB sesuai NFR-17).

---

## 👥 8. Hak Cipta & Pengembang
- **Program Studi Informatika**, Universitas Maritim Raja Ali Haji (UMRAH)
- Dosen Pengampu: Marisha Pertiwi, S.Tr.Kom., M.Kom & Hendra Kurniawan, S.Kom., M.Sc.Eng., Ph.D
- Pengembang Utama: Muhammad Adib Haryadi (NIM 2401020076) & Tim Mahasiswa INF11119
