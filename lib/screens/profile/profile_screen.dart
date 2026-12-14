import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../services/error_messages.dart';
import '../../state/app_scope.dart';
import '../../widgets/cv_card.dart';
import '../../widgets/interview_tile.dart';
import '../../widgets/responsive_body.dart';

/// S8 – profile: the account (feature 6), saved data and "delete all"
/// (feature 3: FR-11). Shown as a tab in HomeShell.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  /// F6-9.
  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('להתנתק?'),
        content: const Text(
          'הראיונות שמורים בחשבון שלך, ויחזרו כשתתחברו שוב. '
          'העותק שעל המכשיר יימחק.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ביטול'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('התנתקות'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      // The app returns to S1 by itself.
      await AppScope.sessionOf(context).signOut();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(explainError(error, action: 'ההתנתקות לא הצליחה')),
        ),
      );
    }
  }

  Future<void> _deleteAll(BuildContext context) async {
    final confirmed = await confirmDelete(
      context,
      title: 'למחוק את כל הנתונים?',
      message:
          'כל הראיונות, התשובות, המשוב וקורות החיים יימחקו מהחשבון '
          'ומהמכשיר. '
          'אי אפשר לבטל את זה.',
      confirmLabel: 'מחק הכל',
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final cv = AppScope.cvOf(context);
      await AppScope.readHistory(context).deleteAll();
      // F5-8: the CV goes too.
      if (cv != null && cv.hasCv) await cv.delete();
      messenger.showSnackBar(const SnackBar(content: Text('כל הנתונים נמחקו')));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(explainError(error, action: 'המחיקה לא הצליחה')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final history = AppScope.historyOf(context);
    final items = history.items;
    final email = _emailOf(context);
    final cvStore = AppScope.cvOf(context);
    final scores = [
      for (final r in items)
        if (r.overallScore != null) r.overallScore!,
    ];
    final average = scores.isEmpty
        ? null
        : scores.reduce((a, b) => a + b) / scores.length;

    // Rebuilds when the CV changes, for "delete all" (F5-8).
    return ListenableBuilder(
      listenable: cvStore ?? const _NoChanges(),
      builder: (context, _) => ResponsiveBody(
        children: [
          Text('פרופיל', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
          if (email != null) ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: Text(email, textDirection: TextDirection.ltr),
                subtitle: const Text('מחובר/ת'),
                trailing: TextButton(
                  key: const Key('signOutButton'),
                  onPressed: () => _signOut(context),
                  child: const Text('התנתקות'),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          const _ManagerEntry(),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: const Text('ראיונות שמורים'),
                  trailing: Text(
                    '${items.length}',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.insights),
                  title: const Text('ציון ממוצע'),
                  trailing: Text(
                    average == null ? '–' : average.toStringAsFixed(1),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
          if (cvStore != null) ...[
            const SizedBox(height: 12),
            CvCard(store: cvStore),
          ],
          const SizedBox(height: 16),
          Text('פרטיות', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.lock_outline),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'הראיונות נשמרים בחשבון שלך, ורק את/ה יכול/ה '
                          'לראות אותם. עותק נשמר גם על המכשיר, כדי '
                          'שההיסטוריה תוצג גם בלי אינטרנט.',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                        side: BorderSide(color: theme.colorScheme.error),
                      ),
                      onPressed: items.isEmpty && !(cvStore?.hasCv ?? false)
                          ? null
                          : () => _deleteAll(context),
                      icon: const Icon(Icons.delete_forever),
                      label: const Text('מחק את כל הנתונים'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String? _emailOf(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    return scope?.session?.user?.email;
  }
}

class _NoChanges implements Listenable {
  const _NoChanges();

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}

/// F8-1: the way into the manager's screen, shown only to managers.
class _ManagerEntry extends StatefulWidget {
  const _ManagerEntry();

  @override
  State<_ManagerEntry> createState() => _ManagerEntryState();
}

class _ManagerEntryState extends State<_ManagerEntry> {
  bool _isManager = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _check();
  }

  Future<void> _check() async {
    final admin = AppScope.adminOf(context);
    if (admin == null) return;
    try {
      final isManager = await admin.isManager();
      if (mounted && isManager != _isManager) {
        setState(() => _isManager = isManager);
      }
    } catch (error) {
      // Not knowing means not showing the entry; the user loses nothing.
      debugPrint('Could not check the manager role: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isManager) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: ListTile(
          key: const Key('managerEntry'),
          leading: const Icon(Icons.admin_panel_settings_outlined),
          title: const Text('ממשק ניהול'),
          subtitle: const Text('מאגר שאלות, הודעה למשתמשים ונתוני שימוש'),
          trailing: const Icon(Icons.chevron_left),
          onTap: () => Navigator.pushNamed(context, AppRoutes.admin),
        ),
      ),
    );
  }
}
