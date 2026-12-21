import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Configuration du projet Firebase « kokoon-bebe » (région Paris).
/// Ces identifiants ne sont pas secrets : la sécurité repose sur les règles
/// Firestore (firestore.rules) et sur la connexion.
class DefaultFirebaseOptions {
  /// null tant que la plateforme n'est pas encore enregistrée dans Firebase.
  static FirebaseOptions? get currentPlatform {
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      _ => null,
    };
  }

  static const web = FirebaseOptions(
    apiKey: 'AIzaSyCy7JEOcB0-GmQUUyT3WHnAHvqzsUtb5pI',
    appId: '1:68240870767:web:6bba47424a13844a0f2c9a',
    messagingSenderId: '68240870767',
    projectId: 'kokoon-bebe',
    authDomain: 'kokoon-bebe.firebaseapp.com',
    storageBucket: 'kokoon-bebe.firebasestorage.app',
  );

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyB6GzmWiEoaFD7ZbhOJh6rlBGDjhypLRGY',
    appId: '1:68240870767:android:8a5e7815eea698d20f2c9a',
    messagingSenderId: '68240870767',
    projectId: 'kokoon-bebe',
    storageBucket: 'kokoon-bebe.firebasestorage.app',
  );
}
