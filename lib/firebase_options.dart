// File generato automaticamente da FlutterFire CLI.
// 
// Per generare questo file, esegui:
// 1. Installa FlutterFire CLI: dart pub global activate flutterfire_cli
// 2. Esegui: flutterfire configure
// 3. Seleziona il progetto Firebase e le piattaforme (Web)
//
// Vedi FIREBASE_SETUP.md per le istruzioni complete.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for ios - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // SOSTITUISCI QUESTO CON I TUOI VALORI DA FIREBASE CONSOLE

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBF6mLhBhgE_ApCQNDA2IeAozknsklfCPk',
    appId: '1:339152918828:web:1b5524feb713fefa87f489',
    messagingSenderId: '339152918828',
    projectId: 'familiaapp-281d9',
    authDomain: 'familiaapp-281d9.firebaseapp.com',
    storageBucket: 'familiaapp-281d9.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAzbdGsV6TbBu7mdOdH91n8VESoanqXR20',
    appId: '1:339152918828:android:35c712ff68ea6bd987f489',
    messagingSenderId: '339152918828',
    projectId: 'familiaapp-281d9',
    storageBucket: 'familiaapp-281d9.firebasestorage.app',
  );

  // Oppure esegui 'flutterfire configure' per generarli automaticamente
}
