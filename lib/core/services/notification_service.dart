import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:seaward/core/constants/app_constants.dart';

/// Top-level background message handler wajib untuk FCM saat aplikasi
/// berada di background / terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('FCM background message received: ${message.messageId}');
}

/// Notification service handling FCM Push, Token Sync, Topic Broadcasts & Real-Time Firestore Bridge
class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  static const String _androidChannelId = 'seaward_status_channel';
  static const String _androidChannelName = 'Status Laporan & Pencairan SeaWard';
  static const String _androidChannelDesc =
      'Notifikasi status verifikasi laporan biota laut dan pencairan poin';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  bool _isInitialized = false;
  StreamSubscription<QuerySnapshot>? _firestoreNotifSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onMessageOpenedSub;
  StreamSubscription<String>? _onTokenRefreshSub;

  String? _listeningUserId;
  final Set<String> _shownNotificationIds = {};
  bool _initialSnapshotLoaded = false;

  void Function(String route)? _onNotificationTap;
  String? _pendingTapRoute;

  void setNotificationTapHandler(void Function(String route) handler) {
    _onNotificationTap = handler;
    final pending = _pendingTapRoute;
    if (pending != null) {
      _pendingTapRoute = null;
      handler(pending);
    }
  }

  String _resolveRouteFromData(Map<String, dynamic> data) {
    final tipe = data['tipe']?.toString() ?? '';
    final reportId = data['id_laporan']?.toString().trim() ?? '';
    if (tipe == 'penarikan') {
      return '/withdrawal-history';
    }
    if (reportId.isNotEmpty) {
      return '/report-detail/$reportId';
    }
    return '/notifications';
  }

  void _dispatchRoute(String route) {
    final handler = _onNotificationTap;
    if (handler != null) {
      handler(route);
    } else {
      _pendingTapRoute = route;
    }
  }

  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;

    // 1. Inisialisasi local notifications & channel Android 8+ secara eksplisit
    if (!kIsWeb) {
      try {
        const androidSettings =
            AndroidInitializationSettings('@mipmap/launcher_icon');
        const initSettings = InitializationSettings(android: androidSettings);

        await _localNotifications.initialize(
          initSettings,
          onDidReceiveNotificationResponse: (response) {
            final payload = response.payload?.trim();
            _dispatchRoute(
              (payload != null && payload.isNotEmpty)
                  ? payload
                  : '/notifications',
            );
          },
        );

        const androidChannel = AndroidNotificationChannel(
          _androidChannelId,
          _androidChannelName,
          description: _androidChannelDesc,
          importance: Importance.high,
        );
        await _localNotifications
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(androidChannel);
      } catch (e) {
        debugPrint('Local notifications init info: $e');
      }
    }

    // 2. Request izin notifikasi (termasuk Android 13+) & siapkan handler FCM
    try {
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        _fcmToken = await _fcm.getToken();
        if (!kIsWeb) {
          unawaited(_fcm.subscribeToTopic('seaward_bintan'));
        }
      }

      // Tangani pesan FCM saat aplikasi di foreground (notification maupun data-only)
      await _onMessageSub?.cancel();
      _onMessageSub = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notification = message.notification;
        final title = notification?.title ??
            message.data['title']?.toString() ??
            'Pembaruan SeaWard';
        final body =
            notification?.body ?? message.data['body']?.toString() ?? '';
        if (notification != null || body.isNotEmpty) {
          showLocalNotification(
            id: message.messageId?.hashCode ?? message.hashCode,
            title: title,
            body: body,
            payload: _resolveRouteFromData(message.data),
          );
        }
      });

      // Tangani ketukan notifikasi FCM saat aplikasi di background
      await _onMessageOpenedSub?.cancel();
      _onMessageOpenedSub =
          FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _dispatchRoute(_resolveRouteFromData(message.data));
      });

      // Tangani ketukan notifikasi FCM saat aplikasi dibuka dari kondisi terminated
      final initialMsg = await _fcm.getInitialMessage();
      if (initialMsg != null) {
        _dispatchRoute(_resolveRouteFromData(initialMsg.data));
      }
    } catch (e) {
      debugPrint('FCM init info: $e');
    }
  }

  /// Menyimpan token FCM perangkat ke dokumen Firestore `Pengguna/{uid}.token_fcm`
  /// dan memperbaruinya secara otomatis saat token di-refresh oleh Firebase.
  Future<void> registerUserFcmToken(String userId) async {
    final cleanUid = userId.trim();
    if (cleanUid.isEmpty) return;

    try {
      final token = _fcmToken ?? await _fcm.getToken();
      if (token != null && token.isNotEmpty) {
        _fcmToken = token;
        await _persistFcmToken(cleanUid, token);
      }

      await _onTokenRefreshSub?.cancel();
      _onTokenRefreshSub = _fcm.onTokenRefresh.listen((newToken) async {
        _fcmToken = newToken;
        await _persistFcmToken(cleanUid, newToken);
      });
    } catch (e) {
      debugPrint('FCM token registration info: $e');
    }
  }

  Future<void> _persistFcmToken(String userId, String token) async {
    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .set({'token_fcm': token}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Persist FCM token info: $e');
    }
  }

  /// Real-Time Firestore Notification Bridge untuk pop-up heads-up di perangkat
  void startListeningUserNotifications(String userId) {
    if (_listeningUserId == userId && _firestoreNotifSub != null) return;
    stopListeningUserNotifications();

    _listeningUserId = userId;
    _initialSnapshotLoaded = false;

    unawaited(registerUserFcmToken(userId));

    try {
      _firestoreNotifSub = FirebaseFirestore.instance
          .collection(AppConstants.notificationsCollection)
          .where('id_pengguna', isEqualTo: userId)
          .limit(30)
          .snapshots()
          .listen((snapshot) {
        if (!_initialSnapshotLoaded) {
          for (final doc in snapshot.docs) {
            _shownNotificationIds.add(doc.id);
          }
          _initialSnapshotLoaded = true;
          return;
        }

        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final doc = change.doc;
            if (!_shownNotificationIds.contains(doc.id)) {
              _shownNotificationIds.add(doc.id);
              final data = doc.data() ?? {};
              final title =
                  data['judul'] as String? ?? 'Pembaruan SeaWard';
              final body = data['pesan'] as String? ??
                  'Ada pembaruan status terbaru pada akun Anda.';
              showLocalNotification(
                id: doc.id.hashCode,
                title: title,
                body: body,
                payload: _resolveRouteFromData(data),
              );
            }
          }
        }
      }, onError: (e) {
        debugPrint('Firestore notification bridge info: $e');
      });
    } catch (e) {
      debugPrint('Failed starting notification bridge: $e');
    }
  }

  void stopListeningUserNotifications() {
    _firestoreNotifSub?.cancel();
    _firestoreNotifSub = null;
    _onTokenRefreshSub?.cancel();
    _onTokenRefreshSub = null;
    _listeningUserId = null;
    _initialSnapshotLoaded = false;
    _shownNotificationIds.clear();
  }

  /// Displays local heads-up notification
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (kIsWeb) return;
    try {
      const androidDetails = AndroidNotificationDetails(
        _androidChannelId,
        _androidChannelName,
        channelDescription: _androidChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
      );

      const notificationDetails = NotificationDetails(android: androidDetails);

      await _localNotifications.show(
        id,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Show local notification info: $e');
    }
  }
}
