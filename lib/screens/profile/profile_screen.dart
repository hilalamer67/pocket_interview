import 'package:material_ui/material_ui.dart';

import '../../state/app_scope.dart';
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
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('ההתנתקות לא הצליחה. נסו שוב.')),
      );
    }
  }

  Future<void> _deleteAll(BuildContext context) async {
    final confirmed = await confirmDelete(
      context,
      title: 'למחוק את כל הנתונים?',
      message:
          'כל הראיונות, התשובות והמשוב יימחקו מהחשבון ומהמכשיר. '
          'אי אפשר לבטל את זה.',
      confirmLabel: 'מחק הכל',
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.readHistory(context).deleteAll();
      messenger.showSnackBar(const SnackBar(content: Text('כל הנתונים נמחקו')));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('המחיקה לא הצליחה. נסו שוב.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final history = AppScope.historyOf(context);
    final items = history.items;
    final email = _emailOf(context);
    final scores = [
      for (final r in items)
        if (r.overallScore != null) r.overallScore!,
    ];
    final average = scores.isEmpty
        ? null
        : scores.reduce((a, b) => a + b) / scores.length;

    return ResponsiveBody(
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
                    onPressed: items.isEmpty ? null : () => _deleteAll(context),
                    icon: const Icon(Icons.delete_forever),
                    label: const Text('מחק את כל הנתונים'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String? _emailOf(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    return scope?.session?.user?.email;
  }
}
