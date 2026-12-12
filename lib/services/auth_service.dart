import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

/// The signed-in user (feature 6).
@immutable
class AppUser {
  const AppUser({required this.id, required this.email});

  final String id;
  final String email;
}

/// What changed in the sign-in state.
enum AuthEvent { signedIn, signedOut, passwordRecovery }

/// How a sign-up ended.
enum SignUpOutcome {
  /// Signed in at once (email confirmation is off).
  signedIn,

  /// An email with a confirmation link was sent (AC-1).
  confirmEmail,
}

enum AuthFailureKind {
  invalidCredentials,
  emailNotConfirmed,
  alreadyRegistered,
  weakPassword,
  samePassword,
  rateLimited,
  linkExpired,
  network,
  other,
}

/// A sign-in problem, with the message the user sees (F6-3).
class AuthFailure implements Exception {
  const AuthFailure(this.kind);

  final AuthFailureKind kind;

  String get message => switch (kind) {
    AuthFailureKind.invalidCredentials => 'האימייל או הסיסמה שגויים.',
    AuthFailureKind.emailNotConfirmed =>
      'צריך לאשר את האימייל. בדקו את תיבת הדואר (גם בספאם).',
    AuthFailureKind.alreadyRegistered => 'האימייל הזה כבר רשום. נסו להתחבר.',
    AuthFailureKind.weakPassword =>
      'הסיסמה חלשה מדי. בחרו סיסמה של 8 תווים לפחות.',
    AuthFailureKind.samePassword => 'הסיסמה החדשה זהה לישנה. בחרו סיסמה אחרת.',
    AuthFailureKind.rateLimited => 'יותר מדי ניסיונות. נסו שוב בעוד כמה דקות.',
    AuthFailureKind.linkExpired => 'הקישור כבר לא בתוקף. בקשו קישור חדש.',
    AuthFailureKind.network => 'אין חיבור לאינטרנט. בדקו את החיבור ונסו שוב.',
    AuthFailureKind.other => 'משהו השתבש. נסו שוב.',
  };

  @override
  String toString() => 'AuthFailure($kind)';
}

/// Email and password accounts (FR-1). The app uses [FirebaseAuthService];
/// tests use a fake. Every method throws [AuthFailure] on failure.
abstract interface class AuthService {
  AppUser? get currentUser;

  /// Changes after the app started: sign-in, sign-out, a reset link opened.
  Stream<AuthEvent> get events;

  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  });

  Future<void> signIn({required String email, required String password});

  /// Emails a link that opens the app to choose a new password (F6-4).
  Future<void> sendPasswordReset(String email);

  Future<void> updatePassword(String password);

  Future<void> signOut();
}

/// Firebase Authentication. A new account is signed in at once; a reset
/// email leads to Firebase's own page for choosing a new password (F6-4).
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({fb.FirebaseAuth? auth})
    : _auth = auth ?? fb.FirebaseAuth.instance {
    // Reset emails in Hebrew.
    unawaited(_auth.setLanguageCode('he'));
  }

  final fb.FirebaseAuth _auth;

  @override
  AppUser? get currentUser => _toUser(_auth.currentUser);

  /// Firebase reports the current state when listened to, then every change.
  @override
  Stream<AuthEvent> get events => _auth.authStateChanges().map(
    (user) => user == null ? AuthEvent.signedOut : AuthEvent.signedIn,
  );

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  }) => _guard(() async {
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return SignUpOutcome.signedIn;
  });

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(
        () =>
            _auth.signInWithEmailAndPassword(email: email, password: password),
      );

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> updatePassword(String password) => _guard(() async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthFailure(AuthFailureKind.other);
    await user.updatePassword(password);
  });

  @override
  Future<void> signOut() => _guard(() => _auth.signOut());

  static AppUser? _toUser(fb.User? user) =>
      user == null ? null : AppUser(id: user.uid, email: user.email ?? '');

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } on fb.FirebaseAuthException catch (error) {
      debugPrint('Auth error: ${error.code} ${error.message}');
      throw AuthFailure(kindOf(error.code));
    } catch (error) {
      debugPrint('Auth request failed: $error');
      throw const AuthFailure(AuthFailureKind.network);
    }
  }

  /// Maps Firebase's error codes to what the user is told.
  @visibleForTesting
  static AuthFailureKind kindOf(String code) => switch (code) {
    'invalid-credential' ||
    'invalid-login-credentials' ||
    'wrong-password' ||
    'user-not-found' ||
    'invalid-email' => AuthFailureKind.invalidCredentials,
    'email-already-in-use' => AuthFailureKind.alreadyRegistered,
    'weak-password' ||
    'password-does-not-meet-requirements' => AuthFailureKind.weakPassword,
    'too-many-requests' => AuthFailureKind.rateLimited,
    'expired-action-code' ||
    'invalid-action-code' => AuthFailureKind.linkExpired,
    'network-request-failed' => AuthFailureKind.network,
    _ => AuthFailureKind.other,
  };
}
