import 'package:material_ui/material_ui.dart';

import '../../state/app_scope.dart';
import '../../widgets/interview_tile.dart';
import '../../widgets/responsive_body.dart';

/// S8 – profile: saved data and "delete all" (feature 3: FR-11).
/// Shown as a tab in HomeShell.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _deleteAll(BuildContext context) async {
    final confirmed = await confirmDelete(
      context,
      title: 'למחוק את כל הנתונים?',
      message:
          'כל הראיונות, התשובות והמשוב יימחקו מהמכשיר. '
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
                    Icon(Icons.phone_android),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'הראיונות והתשובות נשמרים רק על המכשיר הזה. '
                        'שום דבר לא נשלח לשרת.',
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
}
