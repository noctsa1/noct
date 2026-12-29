import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Konfigurasi Firebase diberikan saat build melalui --dart-define.
/// Android dan Web harus memakai App ID masing-masing dari project Firebase
/// yang sama. Jangan menaruh Service Account di aplikasi klien.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    const apiKey = String.fromEnvironment('NOCT_FIREBASE_API_KEY');
    const senderId = String.fromEnvironment(
      'NOCT_FIREBASE_MESSAGING_SENDER_ID',
    );
    const projectId = String.fromEnvironment('NOCT_FIREBASE_PROJECT_ID');

    if (kIsWeb) {
      const webAppId = String.fromEnvironment(
        'NOCT_FIREBASE_WEB_APP_ID',
      );
      const configuredAuthDomain = String.fromEnvironment(
        'NOCT_FIREBASE_AUTH_DOMAIN',
      );
      return FirebaseOptions(
        apiKey: apiKey,
        appId: webAppId,
        messagingSenderId: senderId,
        projectId: projectId,
        authDomain: configuredAuthDomain.isEmpty
            ? '$projectId.firebaseapp.com'
            : configuredAuthDomain,
      );
    }

    return const FirebaseOptions(
      apiKey: String.fromEnvironment('NOCT_FIREBASE_API_KEY'),
      appId: String.fromEnvironment('NOCT_FIREBASE_APP_ID'),
      messagingSenderId: String.fromEnvironment(
        'NOCT_FIREBASE_MESSAGING_SENDER_ID',
      ),
      projectId: String.fromEnvironment('NOCT_FIREBASE_PROJECT_ID'),
    );
  }
}
