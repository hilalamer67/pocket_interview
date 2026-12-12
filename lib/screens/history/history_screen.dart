import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../models/interview_result.dart';
import '../../services/error_messages.dart';
import '../../state/app_scope.dart';
import '../../widgets/interview_tile.dart';
import '../../widgets/notice_banner.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';
import '../../widgets/score_chart.dart';

/// S7 – every saved interview, newest first, with a score chart
/// (feature 3: FR-10, FR-11, FR-15). Shown as a tab in HomeShell.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<void> _delete(BuildContext context, InterviewResult result) async {
    final confirmed = await confirmDelete(
      context,
      title: 'למחוק את הראיון?',
      message:
          'הראיון "${result.interview.jobTitle}" יימחק מהמכשיר, '
          'עם כל התשובות והמשוב. אי אפשר לבטל את זה.',
      confirmLabel: 'מחק',
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.readHistory(context).delete(result.id);
      messenger.showSnackBar(const SnackBar(content: Text('הראיון נמחק')));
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
    final history = AppScope.historyOf(context);
    final theme = Theme.of(context);

    if (!history.isLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    final items = history.items;
    if (items.isEmpty) {
      return ResponsiveBody(
        bottom: PrimaryButton(
          label: 'ראיון חדש',
          icon: Icons.add,
          onPressed: () => Navigator.pushNamed(context, AppRoutes.setup),
        ),
        children: [
          const SizedBox(height: 48),
          Icon(Icons.history, size: 64, color: theme.colorScheme.outline),
          const SizedBox(height: 16),
          Text(
            'אין עדיין ראיונות',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            history.loadFailed
                ? history.loadError ?? 'לא הצלחנו לטעון את הראיונות השמורים.'
                : 'כל ראיון שתסיימו יישמר כאן, עם הציון והמשוב.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    final chartPoints = [
      for (final r in history.chronological)
        (date: r.completedAt, score: r.overallScore ?? 0),
    ];
    return ResponsiveBody(
      children: [
        Text('היסטוריית ראיונות', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 12),
        if (history.offlineNotice != null) ...[
          NoticeBanner(message: history.offlineNotice!),
          const SizedBox(height: 12),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'הציון הכללי לאורך זמן',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                if (chartPoints.length >= 2)
                  ScoreChart(points: chartPoints)
                else
                  const Text('הגרף יופיע אחרי 2 ראיונות.'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          countLabel(items.length, one: 'ראיון אחד', many: 'ראיונות'),
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        for (final result in items)
          InterviewTile(
            key: ValueKey(result.id),
            result: result,
            onDelete: () => _delete(context, result),
          ),
      ],
    );
  }
}
