import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase configuration for the English Master AI web app.
///
/// Regenerate with FlutterFire CLI when adding native platform configuration.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;

    throw UnsupportedError(
      'Firebase options are currently configured for web only.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC1idz1l-w_Lw-bKn4B-eU377Wt1cHVjHU',
    appId: '1:644011033965:web:8d00dc7ab567a7532b8664',
    messagingSenderId: '644011033965',
    projectId: 'english-master-ai-93aef',
    authDomain: 'english-master-ai-93aef.firebaseapp.com',
    storageBucket: 'english-master-ai-93aef.firebasestorage.app',
    measurementId: 'G-E1EWK8BS4L',
  );
}
