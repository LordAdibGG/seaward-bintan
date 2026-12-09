import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions belum dikonfigurasi untuk platform ini.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBiaiW0pKDXjz8_-SImfrGfXkZ5t67AvQs',
    appId: '1:979557266340:android:cd5f42ebfd9b99b2294731',
    messagingSenderId: '979557266340',
    projectId: 'seaward-bintan',
    storageBucket: 'seaward-bintan.firebasestorage.app',
  );

  /// Konfigurasi Flutter Web untuk project `seaward-bintan`.
  /// Jika Anda menambahkan Web App baru di Firebase Console, perbarui `appId` Web di sini.
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBiaiW0pKDXjz8_-SImfrGfXkZ5t67AvQs',
    appId: '1:979557266340:android:cd5f42ebfd9b99b2294731',
    messagingSenderId: '979557266340',
    projectId: 'seaward-bintan',
    authDomain: 'seaward-bintan.firebaseapp.com',
    storageBucket: 'seaward-bintan.firebasestorage.app',
  );
}
