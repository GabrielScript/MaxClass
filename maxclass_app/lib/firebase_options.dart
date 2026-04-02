// Gerado com base no projeto Firebase maxclass-9d5f0.
// Re-execute `flutterfire configure` se precisar atualizar.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions não configurado para esta plataforma.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBnbAdVJ9tvjYvRvSl8ukYKSwsMUcK-TIA',
    appId: '1:176990587388:android:edf528818786f51529ca79',
    messagingSenderId: '176990587388',
    projectId: 'maxclass-9d5f0',
    storageBucket: 'maxclass-9d5f0.firebasestorage.app',
  );
}
