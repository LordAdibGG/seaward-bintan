import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:http/http.dart' as http;
import 'package:seaward/core/config/api_config.dart';
import 'package:seaward/core/errors/app_exception.dart';

/// Service HTTP REST API terpusat menuju Backend Node.js + Express + MySQL Laragon.
/// - Otomatis melampirkan `Authorization: Bearer <Firebase_ID_Token>`.
/// - Otomatis mencoba kandidat Base URL alternatif (`127.0.0.1` adb reverse, `10.0.2.2` Emulator NAT,
///   dan IP LAN komputer) apabila jalur utama terhalang Windows Firewall / jaringan emulator.
class ApiClientService {
  final http.Client _httpClient;
  final FirebaseAuth? _injectedAuth;
  String? _workingBaseUrl;
  DateTime? _unreachableUntil;

  static const Duration _offlineCooldown = Duration(seconds: 30);

  ApiClientService({
    http.Client? httpClient,
    FirebaseAuth? firebaseAuth,
  })  : _httpClient = httpClient ?? http.Client(),
        _injectedAuth = firebaseAuth;

  /// Menghapus cache cooldown agar permintaan berikutnya langsung mencoba
  /// menghubungi server backend kembali (mis. saat tombol Muat Ulang ditekan).
  void resetReachabilityCache() {
    _unreachableUntil = null;
  }

  FirebaseAuth get _firebaseAuth => _injectedAuth ?? FirebaseAuth.instance;

  Future<Map<String, String>> _buildHeaders({
    bool forceRefreshToken = false,
  }) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw const ApiException(
        'Sesi login tidak ditemukan. Silakan masuk terlebih dahulu.',
        statusCode: 401,
        code: 'UNAUTHENTICATED',
      );
    }

    final idToken = await user.getIdToken(forceRefreshToken);
    if (idToken == null || idToken.isEmpty) {
      throw const ApiException(
        'Gagal memperoleh Firebase ID Token.',
        statusCode: 401,
        code: 'EMPTY_ID_TOKEN',
      );
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $idToken',
    };
  }

  Uri _buildUriForBase(
    String base,
    String path, [
    Map<String, dynamic>? queryParameters,
  ]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$base$normalizedPath');

    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }

    final cleanQuery = <String, String>{};
    queryParameters.forEach((key, value) {
      if (value != null && value.toString().trim().isNotEmpty) {
        cleanQuery[key] = value.toString();
      }
    });

    return uri.replace(queryParameters: cleanQuery.isEmpty ? null : cleanQuery);
  }

  List<String> _orderedCandidateBases() {
    final all = ApiConfig.candidateBaseUrls;
    if (_workingBaseUrl != null && all.contains(_workingBaseUrl)) {
      return <String>[
        _workingBaseUrl!,
        ...all.where((b) => b != _workingBaseUrl),
      ];
    }
    return all;
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return _sendWithMultiHostFallback(
      (base, headers, timeout) => _httpClient
          .get(_buildUriForBase(base, path, queryParameters), headers: headers)
          .timeout(timeout),
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final encodedBody = jsonEncode(body ?? <String, dynamic>{});
    return _sendWithMultiHostFallback(
      (base, headers, timeout) => _httpClient
          .post(
            _buildUriForBase(base, path),
            headers: headers,
            body: encodedBody,
          )
          .timeout(timeout),
    );
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final encodedBody = jsonEncode(body ?? <String, dynamic>{});
    return _sendWithMultiHostFallback(
      (base, headers, timeout) => _httpClient
          .put(
            _buildUriForBase(base, path),
            headers: headers,
            body: encodedBody,
          )
          .timeout(timeout),
    );
  }

  Future<Map<String, dynamic>> delete(String path) async {
    return _sendWithMultiHostFallback(
      (base, headers, timeout) => _httpClient
          .delete(_buildUriForBase(base, path), headers: headers)
          .timeout(timeout),
    );
  }

  Future<Map<String, dynamic>> _sendWithMultiHostFallback(
    Future<http.Response> Function(
      String base,
      Map<String, String> headers,
      Duration timeout,
    ) requestFn,
  ) async {
    final now = DateTime.now();
    if (_unreachableUntil != null && now.isBefore(_unreachableUntil!)) {
      throw _buildUnreachableException(null, _orderedCandidateBases());
    }

    final headers = await _buildHeaders(forceRefreshToken: false);
    final candidates = _orderedCandidateBases();
    Object? lastConnectionError;

    for (int i = 0; i < candidates.length; i++) {
      final candidateBase = candidates[i];
      final Duration timeout;
      if (ApiConfig.isLocalDemoBackend) {
        timeout = ApiConfig.localDemoAttemptTimeout;
      } else {
        timeout = i == 0
            ? ApiConfig.requestTimeout
            : ApiConfig.fallbackAttemptTimeout;
      }

      try {
        http.Response response =
            await requestFn(candidateBase, headers, timeout);

        // Berhasil terhubung ke host ini -> kunci sebagai host aktif & hapus cooldown
        _workingBaseUrl = candidateBase;
        _unreachableUntil = null;

        if (response.statusCode == 401 &&
            response.body.contains('INVALID_FIREBASE_TOKEN')) {
          final freshHeaders = await _buildHeaders(forceRefreshToken: true);
          response = await requestFn(
            candidateBase,
            freshHeaders,
            ApiConfig.requestTimeout,
          );
        }

        return _parseResponse(response);
      } on ApiException {
        _unreachableUntil = null;
        rethrow;
      } on SocketException catch (e) {
        lastConnectionError = e.message;
        continue;
      } on TimeoutException {
        lastConnectionError = 'koneksi timeout';
        continue;
      } on http.ClientException catch (e) {
        lastConnectionError = e.message;
        continue;
      }
    }

    _unreachableUntil = DateTime.now().add(_offlineCooldown);
    throw _buildUnreachableException(lastConnectionError, candidates);
  }

  ApiException _buildUnreachableException(
    Object? lastConnectionError,
    List<String> candidates,
  ) {
    return ApiException(
      kReleaseMode
          ? 'Server poin sedang offline atau berada di jaringan lokal berbeda. '
              'Fitur utama (Katalog, Lapor, Kuis, & Edukasi) tetap berjalan normal via Firebase Cloud.'
          : 'Gagal menjangkau server backend (${candidates.join(" / ")}). '
              'Detail: ${lastConnectionError ?? "tidak terjangkau"}. '
              'Pastikan backend Node.js menyala di port 3000.',
      code: 'API_UNREACHABLE',
    );
  }

  Map<String, dynamic> _parseResponse(http.Response response) {
    Map<String, dynamic> decoded = <String, dynamic>{};
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        throw ApiException(
          'Format respons dari server tidak valid (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
          code: 'INVALID_JSON_RESPONSE',
        );
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final message = decoded['message']?.toString() ??
        'Permintaan gagal diproses oleh server (HTTP ${response.statusCode}).';
    final errorCode =
        decoded['code']?.toString() ?? 'HTTP_${response.statusCode}';

    if (errorCode == 'ACCOUNT_DEACTIVATED') {
      throw DeactivatedAccountException(message, errorCode);
    }

    throw ApiException(
      message,
      statusCode: response.statusCode,
      code: errorCode,
      details: decoded['errors'] ?? decoded['details'],
    );
  }

  void dispose() {
    _httpClient.close();
  }
}
