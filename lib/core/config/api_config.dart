import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Konfigurasi terpusat Base URL REST API Backend Node.js + MySQL Laragon.
///
/// Mendukung multi-host fallback otomatis di Android:
/// 1. `http://10.0.2.2:3000/api` (IP khusus Android Emulator menuju Windows Host)
/// 2. `http://127.0.0.1:3000/api` (Jalur `adb reverse tcp:3000 tcp:3000` — menembus Windows Firewall!)
/// 3. `http://192.168.101.70:3000/api` (IPv4 LAN PC Anda untuk HP Fisik / jaringan lokal)
class ApiConfig {
  ApiConfig._();

  static const int backendPort = 3000;

  /// Ubah ke `true` jika mengutamakan koneksi langsung dari HP fisik (satu WiFi/LAN)
  static const bool _usePhysicalDevice = false;

  /// IPv4 komputer Anda saat ini (terdeteksi: 192.168.101.70 — sesuaikan jika berganti WiFi)
  static const String _lanIpAddress = '192.168.101.70';

  static const String _envOverrideUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl => candidateBaseUrls.first;

  /// Daftar kandidat Base URL yang akan dicoba otomatis oleh `ApiClientService`
  /// apabila jalur pertama terhalang Firewall / NAT Emulator.
  static List<String> get candidateBaseUrls {
    if (_envOverrideUrl.isNotEmpty) {
      return <String>[_envOverrideUrl];
    }

    if (kIsWeb) {
      return <String>['http://localhost:$backendPort/api'];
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

    return <String>['http://localhost:$backendPort/api'];
  }

  static const Duration requestTimeout = Duration(seconds: 8);
  static const Duration fallbackAttemptTimeout = Duration(seconds: 4);
}
