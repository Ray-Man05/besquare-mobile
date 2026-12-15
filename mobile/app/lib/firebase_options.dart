// Client configuration of the Firebase project "BeSquare"
// (besquare-smart-attendance), read with `firebase apps:sdkconfig`.
// These values identify the project; they are not secrets: access to the
// data is controlled by the Firestore security rules (firebase/firestore.rules).
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (!kIsWeb) {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          return android;
        case TargetPlatform.iOS:
          return ios;
        default:
          break;
      }
    }
    throw UnsupportedError('BeSquare is configured for Android and iOS only.');
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCa5KyZgq2bMl_Um9bXsTFPZ6KMnYhVxQA',
    appId: '1:766579304729:android:8216b64a2efba974bc3d88',
    messagingSenderId: '766579304729',
    projectId: 'besquare-smart-attendance',
    storageBucket: 'besquare-smart-attendance.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyApKDeZRpZTxet5DMPDrG_T-aDo6xBC7WI',
    appId: '1:766579304729:ios:8b07ca829a6e8fa2bc3d88',
    messagingSenderId: '766579304729',
    projectId: 'besquare-smart-attendance',
    storageBucket: 'besquare-smart-attendance.firebasestorage.app',
    iosBundleId: 'com.fstmarrakech.smartAbsence',
  );
}
