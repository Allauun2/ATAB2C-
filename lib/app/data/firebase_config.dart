import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// The SafarPlus Firebase project, for push notifications. These are client
/// identifiers, not secrets (Firebase puts the same values in
/// google-services.json / GoogleService-Info.plist).
///
/// Fill them in from the Firebase console (Project settings → Your apps) once
/// the project exists, or run `flutterfire configure` and copy the values
/// across. While they are empty the app simply does not register for push.
class FirebaseConfig {
  static const projectId = 'safarplus-515516';
  static const messagingSenderId = '930604107418';

  static const androidApiKey = 'AIzaSyBfs0Fq3wWjylDZvewbhH8VhpJ3sxZ53j8';
  static const androidAppId = '1:930604107418:android:d656056653b22a425fc123';

  static const iosApiKey = 'AIzaSyBtqB3qUEarui1hR2EwAH2EMvFGseNQDyQ';
  static const iosAppId = '1:930604107418:ios:e81434bd8749b0095fc123';
  static const iosBundleId = 'so.safarplus.app';

  static FirebaseOptions? get current {
    if (kIsWeb || projectId.isEmpty) return null;
    if (defaultTargetPlatform == TargetPlatform.android && androidAppId.isNotEmpty) {
      return const FirebaseOptions(
          apiKey: androidApiKey, appId: androidAppId, messagingSenderId: messagingSenderId, projectId: projectId);
    }
    if (defaultTargetPlatform == TargetPlatform.iOS && iosAppId.isNotEmpty) {
      return const FirebaseOptions(
          apiKey: iosApiKey, appId: iosAppId, messagingSenderId: messagingSenderId, projectId: projectId,
          iosBundleId: iosBundleId);
    }
    return null;
  }
}
