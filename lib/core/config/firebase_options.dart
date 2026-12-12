import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// The Firebase project's public settings (features 5–7).
///
/// These values identify the project; they are not secrets. Access is
/// limited by the Firestore security rules (firestore.rules) and by
/// sign-in. The Gemini key is never here: Firebase AI Logic keeps it on
/// Google's servers.
abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    throw UnsupportedError(
      'Only the web app is set up in Firebase so far '
      '(flutterfire configure adds Android and iOS).',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAzU6BoKmW2EkWzAQYQ8I1s8geMb44oxlU',
    appId: '1:474948737163:web:e755bee1cce0317b2c1c8e',
    messagingSenderId: '474948737163',
    projectId: 'pocket-interview-863b1',
    authDomain: 'pocket-interview-863b1.firebaseapp.com',
    storageBucket: 'pocket-interview-863b1.firebasestorage.app',
  );
}
