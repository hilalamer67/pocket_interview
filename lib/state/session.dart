import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import '../services/cloud_interview_repository.dart';
import '../services/interview_repository.dart';
import '../services/cv_service.dart';
import 'cv_store.dart';
import 'history_store.dart';

/// Who is signed in, and whose interviews [history] shows (feature 6).
class Session extends ChangeNotifier {
  Session({
    required this.auth,
    required this.history,
    required this.repositoryFor,
    this.cv,
    this.cvRepositoryFor,
    this.cvReaderFor,
  }) {
    final user = auth.currentUser;
    if (user != null) _open(user);
    _subscription = auth.events.listen(_onEvent);
  }

  final AuthService auth;
  final HistoryStore history;
  final InterviewRepository Function(AppUser user) repositoryFor;

  /// The user's CV (feature 5), switched with the account like [history].
  final CvStore? cv;
  final CvRepository Function(AppUser user)? cvRepositoryFor;
  final CvReader? Function(AppUser user)? cvReaderFor;
  late final StreamSubscription<AuthEvent> _subscription;

  AppUser? _user;
  AppUser? get user => _user;
  bool get isSignedIn => _user != null;

  /// Set when an emailed reset link opened the app (F6-4). The app shows
  /// the new-password dialog and calls [passwordRecoveryHandled].
  bool _passwordRecovery = false;
  bool get passwordRecovery => _passwordRecovery;

  void passwordRecoveryHandled() => _passwordRecovery = false;

  void _open(AppUser user) {
    _user = user;
    history.useRepository(repositoryFor(user));
    final cvRepository = cvRepositoryFor?.call(user);
    if (cv != null && cvRepository != null) {
      cv!.useRepository(cvRepository, reader: cvReaderFor?.call(user));
    }
  }

  void _onEvent(AuthEvent event) {
    switch (event) {
      case AuthEvent.signedIn:
        final user = auth.currentUser;
        // Firebase also reports the current user when first listened to.
        if (user != null && user.id != _user?.id) _open(user);
      case AuthEvent.passwordRecovery:
        final user = auth.currentUser;
        if (user != null && user.id != _user?.id) _open(user);
        _passwordRecovery = true;
      case AuthEvent.signedOut:
        if (_user == null) return;
        // E.g. the session ended on another device: still clear this one.
        _closeAccount();
    }
    notifyListeners();
  }

  /// "התנתקות" (F6-9): upload what is waiting, sign out, clear the device.
  Future<void> signOut() async {
    final repository = history.repository;
    if (repository is CloudInterviewRepository) await repository.sync();
    await auth.signOut();
    if (_user != null) {
      _closeAccount();
      notifyListeners();
    }
  }

  void _closeAccount() {
    final repository = history.repository;
    _user = null;
    if (repository is CloudInterviewRepository) {
      unawaited(repository.clearDevice());
    }
    history.useRepository(InMemoryInterviewRepository());
    cv?.useRepository(InMemoryCvRepository());
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
