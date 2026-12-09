# Panduan Build Release APK & Penandatanganan (Signing) — SeaWard
## Rujukan: SRS v3.1 NFR-11, NFR-17, NFR-27, NFR-28

---

## 1. Persyaratan Lingkungan Build
- **Target OS:** Android 8.0 (API 26) ke atas (minSdk 26)
- **Target SDK:** 36 (Android 16) sesuai RPS INF11119
- **Flutter SDK:** Flutter Stable 3.24+
- **Ukuran APK Target:** Maksimal 60 MB (NFR-17)

---

## 2. Membuat Upload Keystore (Satu Kali)
Jalankan perintah `keytool` dari terminal untuk membuat file keystore release:

```bash
keytool -genkey -v -keystore seaward-release-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias seaward -storetype JKS
```

Simpan file `seaward-release-key.jks` di dalam direktori `android/app/`.

> **PENTING (NFR-28):** Jangan pernah commit file `.jks` atau kata sandi keystore ke dalam repositori Git! Tambahkan `*.jks` dan `key.properties` ke dalam `.gitignore`.

---

## 3. Konfigurasi `key.properties`
Buat berkas `android/key.properties`:
```properties
storePassword=KATA_SANDI_KEYSTORE_ANDA
keyPassword=KATA_SANDI_KEY_ANDA
keyAlias=seaward
storeFile=seaward-release-key.jks
```

---

## 4. Konfigurasi `android/app/build.gradle`
Pastikan blok penandatanganan (signingConfigs) release diatur di `android/app/build.gradle`:

```groovy
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    defaultConfig {
        minSdkVersion 26
        targetSdkVersion 36
        versionCode 1
        versionName "1.0.0-rc1"
    }

    signingConfigs {
        release {
            if (keystorePropertiesFile.exists()) {
                keyAlias keystoreProperties['keyAlias']
                keyPassword keystoreProperties['keyPassword']
                storeFile file(keystoreProperties['storeFile'])
                storePassword keystoreProperties['storePassword']
            }
        }
    }

    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
    }
}
```

---

## 5. Menjalankan Build APK / AAB
Jalankan perintah build:

```bash
# Build APK Release Bertanda Tangan:
flutter build apk --release

# Atau Build Android App Bundle (AAB):
flutter build appbundle --release
```

Berkas keluaran APK bertanda tangan akan berada di:
`build/app/outputs/flutter-apk/app-release.apk`
Uji ukuran file untuk memastikan tidak melebihi batas 60 MB (NFR-17).
