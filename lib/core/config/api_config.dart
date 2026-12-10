import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, kReleaseMode;

/// Konfigurasi terpusat Base URL REST API Backend Node.js + MySQL.
///
/// - Mode Release (`kReleaseMode`): wajib menggunakan HTTPS (melalui
///   `--dart-define=API_BASE_URL=https://...` atau domain produksi default).
/// - Mode Debug/Profile (Android Emulator / HP Fisik / Web lokal): mendukung
///   multi-host fallback otomatis (`127.0.0.1` via `adb reverse`, `10.0.2.2`, & LAN).
class ApiConfig {
  ApiConfig._();

  static const int backendPort = 3000;

  /// Ubah ke `true` jika mengutamakan koneksi langsung dari HP fisik (satu WiFi/LAN)
  static const bool _usePhysicalDevice = false;

  /// IPv4 LAN komputer untuk pengujian lokal pada HP fisik (hanya aktif di debug mode)
  static const String _lanIpAddress = '192.168.101.70';

  static const String _envOverrideUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl => candidateBaseUrls.first;

  static List<String> get candidateBaseUrls {
    if (_envOverrideUrl.isNotEmpty) {
      if (kReleaseMode && !_envOverrideUrl.startsWith('https://')) {
        throw StateError(
          'API_BASE_URL pada build release wajib menggunakan protokol HTTPS.',
        );
      }
      return <String>[_envOverrideUrl];
    }

    if (kReleaseMode) {
      // TODO: Ganti dengan domain HTTPS produksi resmi saat deploy backend ke VPS/Cloud
      return const <String>['https://api.seaward-bintan.id/api'];
    }

    if (kIsWeb) {
      return const <String>['http://localhost:$backendPort/api'];
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      if (_usePhysicalDevice) {
        return <String>[
          'http://$_lanIpAddress:$backendPort/api',
          'http://127.0.0.1:$backendPort/api',
          'http://10.0.2.2:$backendPort/api',
        ];
      }
      return <String>[
        'http://127.0.0.1:$backendPort/api',
        'http://10.0.2.2:$backendPort/api',
        'http://$_lanIpAddress:$backendPort/api',
      ];
    }

    return const <String>['http://localhost:$backendPort/api'];
  }

  static const Duration requestTimeout = Duration(seconds: 8);
  static const Duration fallbackAttemptTimeout = Duration(seconds: 4);
}
