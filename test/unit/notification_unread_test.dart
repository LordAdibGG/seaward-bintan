import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seaward/data/models/notification_model.dart';
import 'package:seaward/viewmodels/notification_viewmodel.dart';

NotificationModel _makeNotif({
  required String id,
  required bool dibaca,
}) {
  return NotificationModel(
    id: id,
    idPengguna: 'user_bintan_1',
    judul: 'Pembaruan Laporan $id',
    pesan: 'Status laporan telah diperbarui.',
    dibaca: dibaca,
    waktu: DateTime(2026, 12, 2, 10, 0),
  );
}

void main() {
  group('Notification Unread Count & Realtime Badge Logic', () {
    test('0 items -> hasUnread is false and countUnread is 0', () {
      const emptyList = <NotificationModel>[];
      expect(NotificationBadgeHelper.countUnread(emptyList), equals(0));
      expect(NotificationBadgeHelper.hasUnread(emptyList), isFalse);
      expect(NotificationBadgeHelper.formatBadgeLabel(0), isEmpty);
    });

    test('Items containing !dibaca -> hasUnread is true and counts accurately (max 9+)', () {
      final list = [
        _makeNotif(id: 'n1', dibaca: false),
        _makeNotif(id: 'n2', dibaca: true),
        _makeNotif(id: 'n3', dibaca: false),
      ];
      expect(NotificationBadgeHelper.countUnread(list), equals(2));
      expect(NotificationBadgeHelper.hasUnread(list), isTrue);
      expect(NotificationBadgeHelper.formatBadgeLabel(2), equals('2'));
      expect(NotificationBadgeHelper.formatBadgeLabel(9), equals('9'));
      expect(NotificationBadgeHelper.formatBadgeLabel(14), equals('9+'));
    });

    test('All items dibaca == true -> hasUnread is false and countUnread is 0', () {
      final allRead = [
        _makeNotif(id: 'n1', dibaca: true),
        _makeNotif(id: 'n2', dibaca: true),
      ];
      expect(NotificationBadgeHelper.countUnread(allRead), equals(0));
      expect(NotificationBadgeHelper.hasUnread(allRead), isFalse);
    });

    test('unreadNotificationCountProvider handles null userId, loading, error, and realtime stream updates', () async {
      final streamController =
          StreamController<List<NotificationModel>>.broadcast();
      addTearDown(streamController.close);

      final container = ProviderContainer(
        overrides: [
          notificationsStreamProvider('user_bintan_1').overrideWith(
            (ref) => streamController.stream,
          ),
        ],
      );
      addTearDown(container.dispose);

      // Keep provider subscription alive so StreamProvider receives realtime events
      final sub = container.listen<int>(
        unreadNotificationCountProvider('user_bintan_1'),
        (_, __) {},
      );
      addTearDown(sub.close);

      // 1. userId null atau kosong -> 0 / tidak ada titik merah
      expect(container.read(unreadNotificationCountProvider(null)), equals(0));
      expect(container.read(hasUnreadNotificationProvider('')), isFalse);

      // 2. Saat masih loading (belum ada emisi) -> titik TIDAK ditampilkan
      expect(
        container.read(unreadNotificationCountProvider('user_bintan_1')),
        equals(0),
      );
      expect(
        container.read(hasUnreadNotificationProvider('user_bintan_1')),
        isFalse,
      );

      // 3. Notifikasi baru masuk -> titik muncul realtime
      streamController.add([
        _makeNotif(id: 'n1', dibaca: false),
        _makeNotif(id: 'n2', dibaca: false),
        _makeNotif(id: 'n3', dibaca: true),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(unreadNotificationCountProvider('user_bintan_1')),
        equals(2),
      );
      expect(
        container.read(hasUnreadNotificationProvider('user_bintan_1')),
        isTrue,
      );

      // 4. Semua ditandai dibaca -> titik langsung hilang otomatis
      streamController.add([
        _makeNotif(id: 'n1', dibaca: true),
        _makeNotif(id: 'n2', dibaca: true),
        _makeNotif(id: 'n3', dibaca: true),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(unreadNotificationCountProvider('user_bintan_1')),
        equals(0),
      );
      expect(
        container.read(hasUnreadNotificationProvider('user_bintan_1')),
        isFalse,
      );

      // 5. Jika stream mengalami error jaringan -> titik tetap tersembunyi tanpa crash
      streamController.addError(Exception('Offline'));
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(unreadNotificationCountProvider('user_bintan_1')),
        equals(0),
      );
      expect(
        container.read(hasUnreadNotificationProvider('user_bintan_1')),
        isFalse,
      );
    });
  });
}
