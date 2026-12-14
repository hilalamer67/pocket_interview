import 'package:flutter/widgets.dart';

import '../services/admin_service.dart';
import 'cv_store.dart';
import 'history_store.dart';
import 'session.dart';

/// Gives every screen the app's [HistoryStore] and rebuilds the screens
/// that read it when it changes.
class AppScope extends InheritedNotifier<HistoryStore> {
  const AppScope({
    super.key,
    required HistoryStore history,
    this.session,
    this.cv,
    this.admin,
    required super.child,
  }) : super(notifier: history);

  /// The signed-in account (feature 6). Null in tests of single screens.
  final Session? session;

  /// The user's CV (feature 5). Null in tests of single screens.
  final CvStore? cv;

  /// The content manager's data (feature 8). Null in tests of single
  /// screens.
  final AdminRepository? admin;

  static AdminRepository? adminOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()?.admin;

  /// The CV store, without listening; wrap readers in a ListenableBuilder.
  static CvStore? cvOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()?.cv;

  /// The session, without listening (S1 and S8 listen to it themselves).
  static Session sessionOf(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope?.session != null, 'No Session in AppScope');
    return scope!.session!;
  }

  /// The store, and a rebuild of [context] whenever it changes.
  static HistoryStore historyOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this widget');
    return scope!.notifier!;
  }

  /// The store, without listening (for button handlers).
  static HistoryStore readHistory(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'No AppScope above this widget');
    return scope!.notifier!;
  }
}
