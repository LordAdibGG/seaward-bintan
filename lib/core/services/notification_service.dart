import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:seaward/core/constants/app_constants.dart';

/// Notification service handling FCM Push, Topic Broadcasts & Real-Time Firestore Bridge (100% Free Spark Tier)
class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  StreamSubscription<QuerySnapshot>? _firestoreNotifSub;
  String? _listeningUserId;
  final Set<String> _shownNotificationIds = {};
  bool _initialSnapshotLoaded = false;

  Future<void> initialize() async {
    // 1. Android notification initialization
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
      const initSettings = InitializationSettings(android: androidSettings);

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (response) {
          // Handle notification click
        },
      );
    } catch (_) {
      // Local notifications fallback if icon/channel is unavailable
    }

    // 2. Request notification permissions & subscribe to topic (100% Free FCM)
    try {
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        _fcmToken = await _fcm.getToken();
        // Subscribe to broadcast topic so Firebase Console > Messaging reaches all users
        unawaited(_fcm.subscribeToTopic('seaward_bintan'));
      }

      // Handle foreground FCM messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notification = message.notification;
        if (notification != null) {
          showLocalNotification(
            id: message.hashCode,
            title: notification.title ?? 'SeaWard Info',
            body: notification.body ?? '',
          );
        }
      });
    } catch (e) {
      debugPrint('FCM init info: $e');
    }
  }

  /// Real-Time Firestore Notification Bridge (100% Free Spark Alternative to Cloud Functions)
  /// Otomatis memunculkan pop-up notifikasi HP saat laporan diverifikasi/ditolak admin
  void startListeningUserNotifications(String userId) {
    if (_listeningUserId == userId && _firestoreNotifSub != null) return;
    stopListeningUserNotifications();

    _listeningUserId = userId;
    _initialSnapshotLoaded = false;

    try {
      _firestoreNotifSub = FirebaseFirestore.instance
          .collection(AppConstants.notificationsCollection)
          .where('id_pengguna', isEqualTo: userId)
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
              final title = data['judul'] as String? ?? 'Pembaruan Laporan SeaWard';
              final body = data['pesan'] as String? ??
                  'Status laporan temuan biota Anda telah diperbarui.';
              showLocalNotification(
                id: doc.id.hashCode,
                title: title,
                body: body,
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
    _listeningUserId = null;
    _initialSnapshotLoaded = false;
  }

  /// Displays local heads-up notification
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        'seaward_status_channel',
        'Status Laporan SeaWard',
        channelDescription: 'Notifikasi status verifikasi dan penolakan laporan biota laut',
        importance: Importance.high,
        priority: Priority.high,
      );

      const notificationDetails = NotificationDetails(android: androidDetails);

      await _localNotifications.show(
        id,
        title,
        body,
        notificationDetails,
      );
    } catch (_) {}
  }
}
