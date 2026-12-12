import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/utils/server_errors.dart';
import 'error_messages.dart';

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
  timeout,
  other,
}

/// A sign-in problem, with the message the user sees (F6-3).
class AuthFailure implements Exception {
  const AuthFailure(this.kind, {this.code, this.source});

  final AuthFailureKind kind;

  /// The server's error code, shown when the cause is not one we know.
  final String? code;

  /// The network error behind [AuthFailureKind.network], to say what
  /// exactly happened (offline, interrupted, insecure…).
  final Object? source;

  String get _networkMessage {
    final source = this.source;
    final problem = source == null ? null : networkProblemOf(source);
    if (problem == null) return noConnectionMessage;
    final c = networkCause(problem);
    return '${c.cause}. ${c.advice}';
  }

  String get _otherMessage {
    final status = int.tryParse(code ?? '');
    if (status != null) {
      final c = httpStatusCause(status);
      return 'ההתחברות נכשלה: ${c.cause}. ${c.advice}';
    }
    return code == null
        ? 'קרתה תקלה לא צפויה בהתחברות. נסו שוב.'
        : 'שרת ההתחברות החזיר שגיאה (קוד $code). נסו שוב בעוד כמה דקות.';
  }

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
    AuthFailureKind.network => _networkMessage,
    AuthFailureKind.timeout => timeoutMessage,
    AuthFailureKind.other => _otherMessage,
  };

  @override
  String toString() => 'AuthFailure($kind)';
}

/// Email and password accounts (FR-1). The app uses [SupabaseAuthService];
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

class SupabaseAuthService implements AuthService {
  SupabaseAuthService({sb.GoTrueClient? client})
    : _auth = client ?? sb.Supabase.instance.client.auth;

  final sb.GoTrueClient _auth;

  /// Where the email links lead back to: the page the app runs on (web).
  /// Must be listed in the project's allowed redirect URLs.
  static String? get _redirectTo =>
      kIsWeb ? Uri.base.replace(fragment: '', query: '').toString() : null;

  @override
  AppUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Stream<AuthEvent> get events => _auth.onAuthStateChange
      .map(
        (state) => switch (state.event) {
          sb.AuthChangeEvent.signedIn => AuthEvent.signedIn,
          sb.AuthChangeEvent.signedOut => AuthEvent.signedOut,
          sb.AuthChangeEvent.passwordRecovery => AuthEvent.passwordRecovery,
          _ => null,
        },
      )
      .where((event) => event != null)
      .cast<AuthEvent>();

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  }) => _guard(() async {
    final response = await _auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: _redirectTo,
    );
    // With email confirmation on, an email that is already registered gets
    // a user without identities instead of an error (no account probing).
    final identities = response.user?.identities;
    if (response.session == null && identities != null && identities.isEmpty) {
      throw const AuthFailure(AuthFailureKind.alreadyRegistered);
    }
    return response.session != null
        ? SignUpOutcome.signedIn
        : SignUpOutcome.confirmEmail;
  });

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _auth.signInWithPassword(email: email, password: password));

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.resetPasswordForEmail(email, redirectTo: _redirectTo));

  @override
  Future<void> updatePassword(String password) =>
      _guard(() => _auth.updateUser(sb.UserAttributes(password: password)));

  @override
  Future<void> signOut() => _guard(() => _auth.signOut());

  static AppUser? _toUser(sb.User? user) =>
      user == null ? null : AppUser(id: user.id, email: user.email ?? '');

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(serverTimeout);
    } on AuthFailure {
      rethrow;
    } on TimeoutException {
      debugPrint('Auth request timed out');
      throw const AuthFailure(AuthFailureKind.timeout);
    } on sb.AuthException catch (error) {
      debugPrint('Auth error: ${error.code} ${error.message}');
      final kind = kindOf(error);
      throw AuthFailure(
        kind,
        code: kind == AuthFailureKind.other
            ? (error.statusCode ?? error.code)
            : error.code,
        source: error,
      );
    } catch (error) {
      // ClientException, SocketException and the like: no connection.
      debugPrint('Auth request failed: $error');
      throw AuthFailure(AuthFailureKind.network, source: error);
    }
  }

  /// Maps Supabase's error codes to what the user is told.
  @visibleForTesting
  static AuthFailureKind kindOf(sb.AuthException error) {
    if (error is sb.AuthRetryableFetchException) return AuthFailureKind.network;
    if (error is sb.AuthWeakPasswordException) {
      return AuthFailureKind.weakPassword;
    }
    return switch (error.code) {
      'invalid_credentials' => AuthFailureKind.invalidCredentials,
      'email_not_confirmed' => AuthFailureKind.emailNotConfirmed,
      'user_already_exists' ||
      'email_exists' => AuthFailureKind.alreadyRegistered,
      'weak_password' => AuthFailureKind.weakPassword,
      'same_password' => AuthFailureKind.samePassword,
      'over_request_rate_limit' ||
      'over_email_send_rate_limit' => AuthFailureKind.rateLimited,
      'otp_expired' || 'flow_state_expired' => AuthFailureKind.linkExpired,
      _ =>
        error.statusCode == '429'
            ? AuthFailureKind.rateLimited
            : AuthFailureKind.other,
    };
  }
}
