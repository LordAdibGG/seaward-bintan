import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seaward/core/providers/app_providers.dart';
import 'package:seaward/data/models/notification_model.dart';

/// Utilitas murni perhitungan status dan label badge notifikasi belum dibaca.
class NotificationBadgeHelper {
  NotificationBadgeHelper._();

  /// Menghitung jumlah notifikasi yang belum dibaca (`!dibaca`).
  static int countUnread(List<NotificationModel> notifications) {
    int count = 0;
    for (final item in notifications) {
      if (!item.dibaca) {
        count++;
      }
    }
    return count;
  }

  /// Mengembalikan `true` hanya apabila terdapat minimal satu notifikasi belum dibaca.
  static bool hasUnread(List<NotificationModel> notifications) {
    return countUnread(notifications) > 0;
  }

  /// Memformat teks badge angka kecil (maksimal "9+").
  static String formatBadgeLabel(int unreadCount) {
    if (unreadCount <= 0) return '';
    if (unreadCount > 9) return '9+';
    return '$unreadCount';
  }
}

/// Mengambil UID pengguna yang sedang aktif secara konsisten dari sesi autentikasi
/// maupun profil (mengembalikan `null` bila belum login).
final currentNotificationUserIdProvider = Provider<String?>((ref) {
  final authUid = ref.watch(authStateStreamProvider).valueOrNull?.uid;
  if (authUid != null && authUid.trim().isNotEmpty) {
    return authUid.trim();
  }
  final profileId = ref.watch(currentUserProfileProvider).valueOrNull?.id;
  if (profileId != null && profileId.trim().isNotEmpty) {
    return profileId.trim();
  }
  return null;
});

/// Stream tunggal daftar notifikasi milik pengguna tertentu dari Firestore.
final notificationsStreamProvider =
    StreamProvider.family<List<NotificationModel>, String>((ref, userId) {
  final trimmed = userId.trim();
  if (trimmed.isEmpty) {
    return Stream.value(const <NotificationModel>[]);
  }
  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.getUserNotificationsStream(trimmed);
});

/// Provider turunan (tanpa membuka stream kedua ke database) yang menghitung
/// jumlah notifikasi `!dibaca`. Saat loading, error, atau `userId == null`,
/// mengembalikan `0` agar indikator merah tetap tersembunyi dengan aman.
final unreadNotificationCountProvider =
    Provider.family<int, String?>((ref, userId) {
  if (userId == null || userId.trim().isEmpty) {
    return 0;
  }
  final asyncNotifications =
      ref.watch(notificationsStreamProvider(userId.trim()));
  return asyncNotifications.maybeWhen(
    data: NotificationBadgeHelper.countUnread,
    orElse: () => 0,
  );
});

/// Provider boolean turunan apakah titik/badge notifikasi perlu ditampilkan.
final hasUnreadNotificationProvider =
    Provider.family<bool, String?>((ref, userId) {
  return ref.watch(unreadNotificationCountProvider(userId)) > 0;
});
