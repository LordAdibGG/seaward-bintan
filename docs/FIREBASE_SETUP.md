# Panduan Konfigurasi Firebase — SeaWard

SeaWard menggunakan Firebase sebagai Backend-as-a-Service (BaaS) sesuai baseline SRS v3.1:
1. **Firebase Authentication** (Email & Password)
2. **Cloud Firestore** (Database dokumen utama)
3. **Firebase Cloud Messaging / FCM** (Notifikasi push percontohan)

---

## 1. Persiapan Proyek Firebase (Spark Plan / Gratis)
1. Buka [Firebase Console](https://console.firebase.google.com/).
2. Klik **Add project**, beri nama `seaward-app` (atau nama unik Anda).
3. Nonaktifkan Google Analytics jika tidak diperlukan, lalu klik **Create project**.

---

## 2. Mengaktifkan Firebase Authentication
1. Di sidebar kiri, buka menu **Build > Authentication**.
2. Klik **Get started**.
3. Di tab **Sign-in method**, pilih **Email/Password**.
4. Aktifkan opsi **Email/Password** (opsi Email link/passwordless biarkan mati).
5. Klik **Save**.

---

## 3. Mengaktifkan Cloud Firestore
1. Di sidebar kiri, buka menu **Build > Firestore Database**.
2. Klik **Create database**.
3. Pilih lokasi database: `asia-southeast2` (Jakarta) atau `asia-southeast1` (Singapura) untuk latensi terbaik dari Bintan / Kepri.
4. Pilih mode: **Start in test mode** atau **Production mode**.
5. Klik **Enable**.

### Menerapkan Aturan Keamanan (Security Rules)
Buka tab **Rules** pada Firestore Database, lalu salin seluruh isi berkas `firestore.rules` yang ada di root proyek SeaWard, kemudian klik **Publish**.

### Menerapkan Composite Indexes
Buka tab **Indexes**, atau deploy file `firestore.indexes.json` menggunakan Firebase CLI:
```bash
firebase deploy --only firestore:indexes
```

---

## 4. Konfigurasi FlutterFire CLI
Pastikan Anda telah menginstal Firebase CLI dan FlutterFire CLI di komputer Anda:
```bash
npm install -g firebase-tools
dart pub global activate flutterfire_cli
```

Login ke Firebase:
```bash
firebase login
```

Jalankan konfigurasi otomatis di folder proyek `seaward`:
```bash
flutterfire configure
```
Pilih proyek Firebase Anda dan pilih platform `android`. Ini akan memperbarui file `lib/firebase_options.dart` dan `android/app/google-services.json` secara otomatis dengan API Key dan App ID resmi proyek Anda.

---

## 5. Menetapkan Akun Administrator Pertama (BR-06)
Peran admin **tidak dapat didaftarkan melalui form registrasi aplikasi** (FR-05). Untuk menetapkan admin:
1. Daftarkan akun baru secara normal di aplikasi (misal: `admin@seaward.id`).
2. Di komputer pengembang, letakkan file `serviceAccountKey.json` di folder `scripts/`.
3. Jalankan skrip Node.js:
```bash
cd scripts
npm install firebase-admin
node admin_claim.js admin@seaward.id
```
4. Akun tersebut kini memiliki Custom Claim `admin: true` dan role `admin` di Firestore. Silakan logout dan login kembali pada aplikasi.
