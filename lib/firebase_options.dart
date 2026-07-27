import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Push is not configured for web.');
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('Push is not supported on this platform.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA3AxLIk4bH4vNF-frgNtLC6vLCA5LVxC4',
    appId: '1:619962956522:android:ceb89f09f58830a20d7593',
    messagingSenderId: '619962956522',
    projectId: 'homai-6e62f',
    storageBucket: 'homai-6e62f.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAqLT-Wi-e-Zl17iAH6SNaloiHU38ZxzK0',
    appId: '1:619962956522:ios:fc3e6aa9067194c80d7593',
    messagingSenderId: '619962956522',
    projectId: 'homai-6e62f',
    storageBucket: 'homai-6e62f.firebasestorage.app',
    iosBundleId: 'com.example.buildingManagementApp',
  );
}
