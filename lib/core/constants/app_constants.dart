/// Application-wide constants derived from SRS SeaWard v3.1
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'SeaWard';
  static const String appVersion = '1.0.0-rc1';
  static const String appDescription =
      'Aplikasi Mobile Pelaporan dan Edukasi Biota Laut Langka di Pulau Bintan';

  // Bintan Bounding Box (BR-03)
  static const double bintanMinLat = 0.5;
  static const double bintanMaxLat = 1.6;
  static const double bintanMinLng = 103.8;
  static const double bintanMaxLng = 105.0;

  // Report Limits (BR-07, FR-13)
  static const int maxReportsPerDay = 10;
  static const int maxDraftsPerDevice = 20;
  static const int draftExpiryDays = 30;
  static const int maxPhotosPerReport = 3;
  static const int minPhotosPerReport = 1;

  // Photo Constraints (FR-08, FR-09)
  static const int maxPhotoSizeBytes = 10 * 1024 * 1024; // 10 MB
  static const int maxCompressedSizeBytes = 1 * 1024 * 1024; // 1 MB target
  static const int maxImageDimension = 1280; // pixels
  static const List<String> allowedPhotoFormats = ['jpg', 'jpeg', 'png'];

  // Validation Rules (Section 3.4)
  static const int minPasswordLength = 8;
  static const int minNameLength = 2;
  static const int maxNameLength = 50;
  static const int minPhoneDigits = 9;
  static const int maxPhoneDigits = 15;
  static const int maxNoteLength = 500;
  static const int minRejectionReasonLength = 10;
  static const int minIndividualCount = 1;
  static const int maxIndividualCount = 999;

  // WIB Offset (BR-07)
  static const int wibUtcOffsetHours = 7;

  // Firestore Collections
  static const String usersCollection = 'Pengguna';
  static const String biotaGroupsCollection = 'KelompokBiota';
  static const String biotaCollection = 'Biota';
  static const String reportsCollection = 'LaporanBiota';
  static const String publicReportsCollection = 'LaporanPublik';
  static const String exactLocationsCollection = 'LokasiTepat';
  static const String reportPhotosCollection = 'FotoLaporan';
  static const String dailyQuotaCollection = 'KuotaHarian';
  static const String articlesCollection = 'Artikel';
  static const String quizzesCollection = 'Kuis';
  static const String quizQuestionsCollection = 'SoalKuis';
  static const String quizHistoryCollection = 'HasilKuis';
  static const String quizProgressCollection = 'ProgresKuis';
  static const String quizBadgesCollection = 'LencanaKuis';
  static const String favoritesCollection = 'BiotaFavorit';
  static const String notificationsCollection = 'Notifikasi';
  static const String contactsCollection = 'KontakInstansi';

  // Cloudinary Configuration
  // TODO: Replace with your Cloudinary cloud name and unsigned upload preset
  static const String cloudinaryCloudName = 'YOUR_CLOUD_NAME';
  static const String cloudinaryUploadPreset = 'YOUR_UNSIGNED_UPLOAD_PRESET';
  static const String cloudinaryUploadUrl =
      'https://api.cloudinary.com/v1_1/$cloudinaryCloudName/image/upload';
  static const String cloudinaryFolder = 'seaward_reports';

  // Biota Groups (FR-20)
  static const Map<String, String> biotaGroups = {
    'mamalia_laut': 'Mamalia Laut',
    'reptil_laut': 'Reptil Laut',
    'ikan': 'Ikan',
    'moluska': 'Moluska',
    'krustasea': 'Krustasea',
    'karang_lamun': 'Karang dan Lamun',
  };

  // Biota Conditions (FR-11)
  static const Map<String, String> biotaConditions = {
    'sehat': 'Hidup dan Sehat',
    'terluka': 'Terluka',
    'terdampar': 'Terdampar',
    'mati': 'Mati',
  };

  // User Backgrounds (FR-04)
  static const Map<String, String> userBackgrounds = {
    'nelayan': 'Nelayan',
    'pelaku_wisata': 'Pelaku Wisata Bahari',
    'pelajar': 'Pelajar/Mahasiswa',
    'umum': 'Masyarakat Umum',
  };

  // Report Status
  static const String statusDraft = 'draf';
  static const String statusPending = 'menunggu';
  static const String statusVerified = 'terverifikasi';
  static const String statusRejected = 'ditolak';
  static const String statusExpired = 'kedaluwarsa';

  // Article Categories (FR-25)
  static const Map<String, String> articleCategories = {
    'ekosistem': 'Ekosistem',
    'konservasi': 'Konservasi',
    'panduan': 'Panduan',
  };

  // IUCN Status
  static const Map<String, String> iucnStatusLabels = {
    'EX': 'Extinct',
    'EW': 'Extinct in the Wild',
    'CR': 'Critically Endangered',
    'EN': 'Endangered',
    'VU': 'Vulnerable',
    'NT': 'Near Threatened',
    'LC': 'Least Concern',
    'DD': 'Data Deficient',
    'NE': 'Not Evaluated',
  };

  // Protection Status
  static const Map<String, String> protectionStatusLabels = {
    'dilindungi': 'Dilindungi',
    'tidak_dilindungi': 'Tidak Dilindungi',
  };

  // 10 Quiz Level Badges & Titles
  static const int quizTotalLevels = 10;
  static const int quizQuestionsPerLevel = 10;

  // TODO: Konfirmasi nilai minimum lulus per level kuis pada SRS SeaWard v3.x.
  // Karena dokumen SRS tidak menetapkan angka kelulusan spesifik di kode sebelumnya,
  // digunakan default 70% (minimal 7 jawaban benar dari 10 soal) agar selaras dengan
  // ambang kelulusan >= 70% pada halaman Riwayat Kuis.
  static const int quizMinPassingPercentage = 70;
  static const int quizMinPassingScore = 7;

  static bool isQuizScorePassing(int score, int totalQuestions) {
    if (totalQuestions <= 0) return false;
    final percentage = (score * 100) / totalQuestions;
    return percentage >= quizMinPassingPercentage;
  }

  static const Map<int, String> quizLevelBadges = {
    1: 'Pemula Laut',
    2: 'Penjelajah Laut',
    3: 'Sahabat Ekosistem',
    4: 'Penjaga Terumbu Karang',
    5: 'Ahli Konservasi',
    6: 'Pelindung Biota Laut',
    7: 'Penjaga Samudra',
    8: 'Pakar Ekosistem',
    9: 'Master Konservasi',
    10: 'Legenda Penjaga Laut',
  };

  static const Map<int, String> quizLevelDescriptions = {
    1: 'Pengenalan dasar biota laut, taksonomi umum, dan lingkungan perairan samudera.',
    2: 'Mengenal biologi mendalam, kebiasaan hidup, dan ancaman pelestarian Duyung (Dugong).',
    3: 'Memahami peranan vital padang lamun, hutan mangrove pesisir, dan cadangan Blue Carbon.',
    4: 'Menyelami keanekaragaman terumbu karang, karang biru, dan ancaman pemutihan karang.',
    5: 'Mendalami spesies penyu laut, siklus hidup tukik, dan program konservasi di Bintan.',
    6: 'Memahami megafauna ikan Hiu Paus, Pari Manta Karang, dan biologi unik Kuda Laut.',
    7: 'Eksplorasi moluska kima raksasa, ketam kelapa, dan keunikan biologis fosil hidup Belangkas.',
    8: 'Menguasai tingkat trofik rantai makanan, bioindikator, dan dinamika estuari pesisir.',
    9: 'Penerapan kode etik interaksi satwa laut, pertolongan terdampar, dan mitigasi bycatch nelayan.',
    10: 'Menguasai payung hukum konservasi, zonasi KKPD Bintan, sanksi pidana, dan kebijakan CITES.',
  };

  // Sync retry delays (exponential backoff)
  static const List<Duration> retryDelays = [
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
  ];
}
