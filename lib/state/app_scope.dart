import 'package:flutter/widgets.dart';

import 'history_store.dart';

/// Gives every screen the app's [HistoryStore] and rebuilds the screens
/// that read it when it changes.
class AppScope extends InheritedNotifier<HistoryStore> {
  const AppScope({
    super.key,
    required HistoryStore history,
    required super.child,
  }) : super(notifier: history);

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
