import 'dart:async';

import 'package:pocket_interview/services/auth_service.dart';

/// Accounts kept in memory; the test decides how Supabase would answer.
class FakeAuthService implements AuthService {
  FakeAuthService({this.confirmEmail = true, AppUser? signedIn})
    : _user = signedIn;

  /// Sign-up needs an emailed confirmation, like the real project.
  bool confirmEmail;

  /// email → password of confirmed accounts.
  final Map<String, String> accounts = {};
  final Set<String> unconfirmed = {};
  final List<String> resetEmailsSent = [];
  String? lastNewPassword;

  /// Makes the next call fail with this.
  AuthFailureKind? failNext;

  AppUser? _user;
  final _events = StreamController<AuthEvent>.broadcast(sync: true);

  void _maybeFail() {
    final kind = failNext;
    failNext = null;
    if (kind != null) throw AuthFailure(kind);
  }

  void _signInAs(String email) {
    _user = AppUser(id: 'id-$email', email: email);
    _events.add(AuthEvent.signedIn);
  }

  /// The user opened the emailed reset link.
  void openResetLink(String email) {
    _user = AppUser(id: 'id-$email', email: email);
    _events.add(AuthEvent.passwordRecovery);
  }

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AuthEvent> get events => _events.stream;

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
  }) async {
    _maybeFail();
    if (accounts.containsKey(email) || unconfirmed.contains(email)) {
      throw const AuthFailure(AuthFailureKind.alreadyRegistered);
    }
    accounts[email] = password;
    if (confirmEmail) {
      unconfirmed.add(email);
      return SignUpOutcome.confirmEmail;
    }
    _signInAs(email);
    return SignUpOutcome.signedIn;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    _maybeFail();
    if (accounts[email] != password) {
      throw const AuthFailure(AuthFailureKind.invalidCredentials);
    }
    if (unconfirmed.contains(email)) {
      throw const AuthFailure(AuthFailureKind.emailNotConfirmed);
    }
    _signInAs(email);
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    _maybeFail();
    resetEmailsSent.add(email);
  }

  @override
  Future<void> updatePassword(String password) async {
    _maybeFail();
    lastNewPassword = password;
    accounts[_user!.email] = password;
  }

  @override
  Future<void> signOut() async {
    _maybeFail();
    _user = null;
    _events.add(AuthEvent.signedOut);
  }
}
