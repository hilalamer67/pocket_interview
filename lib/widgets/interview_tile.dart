import 'package:material_ui/material_ui.dart';

import '../core/routes/app_routes.dart';
import '../core/utils/formatters.dart';
import '../models/interview_result.dart';
import '../screens/summary/summary_screen.dart';

/// A saved interview in a list (S2, S7): job title, date and score.
/// Tapping opens its summary (S6).
class InterviewTile extends StatelessWidget {
  const InterviewTile({super.key, required this.result, this.onDelete});

  final InterviewResult result;

  /// Shows a delete button when set (S7).
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final score = result.overallScore;
    final questions = result.interview.questions.length;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Text(
            score == null ? '–' : score.toStringAsFixed(1),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          result.interview.jobTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${formatDate(result.completedAt)} · '
          '${countLabel(questions, one: 'שאלה אחת', many: 'שאלות')}',
        ),
        trailing: onDelete == null
            ? const Icon(Icons.chevron_left)
            : IconButton(
                tooltip: 'מחק ראיון',
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.summary,
          arguments: SummaryArgs(result: result, fromHistory: true),
        ),
      ),
    );
  }
}

/// Asks before deleting; true when the user confirmed.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('ביטול'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
