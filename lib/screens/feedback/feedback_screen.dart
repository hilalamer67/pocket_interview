import 'package:material_ui/material_ui.dart';

import '../../models/answer.dart';
import '../../models/interview_settings.dart';
import '../../models/question.dart';
import '../../services/feedback_texts.dart';
import '../../widgets/feedback_cards.dart';
import '../../widgets/notice_banner.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';

/// What the user chose on S5. Returned to S4 with `Navigator.pop`.
enum FeedbackAction { next, retry }

/// Everything S5 needs, passed as the route's arguments.
class FeedbackArgs {
  const FeedbackArgs({
    required this.question,
    required this.answer,
    required this.language,
    required this.isLastQuestion,
    this.previousAverage,
  });

  final Question question;
  final Answer answer;
  final InterviewLanguage language;
  final bool isLastQuestion;

  /// Average of the previous attempt at the same question, if any (F2-8).
  final double? previousAverage;
}

/// S5 – feedback on one answer (feature 2, FR-7).
class FeedbackScreen extends StatelessWidget {
  const FeedbackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments as FeedbackArgs?;
    if (args == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('משוב')),
        body: const Center(child: Text('לא נמצא משוב')),
      );
    }
    final feedback = args.answer.feedback;
    final direction = args.language.textDirection;

    return Scaffold(
      appBar: AppBar(title: Text('משוב לשאלה ${args.question.order}')),
      body: ResponsiveBody(
        bottom: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, FeedbackAction.retry),
                icon: const Icon(Icons.replay),
                label: const Text('ענה שוב'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PrimaryButton(
                label: args.isLastQuestion ? 'לסיכום הראיון' : 'לשאלה הבאה',
                onPressed: () => Navigator.pop(context, FeedbackAction.next),
              ),
            ),
          ],
        ),
        children: [
          if (feedback.backupCause != null) ...[
            NoticeBanner(
              message:
                  'ה-AI לא זמין כרגע (${feedback.backupCause}), אז המשוב '
                  'נבנה במצב בסיסי ופחות מדויק.',
            ),
            const SizedBox(height: 12),
          ],
          _ScoreHeader(
            average: feedback.average,
            attemptNo: args.answer.attemptNo,
            previousAverage: args.previousAverage,
          ),
          const SizedBox(height: 16),
          ScoresCard(feedback: feedback),
          const SizedBox(height: 16),
          BulletCard(
            title: 'מה היה טוב',
            icon: Icons.check_circle,
            color: Colors.green.shade700,
            items: feedback.strengths,
            textDirection: direction,
          ),
          const SizedBox(height: 16),
          BulletCard(
            title: 'מה לשפר',
            icon: Icons.lightbulb,
            color: Colors.orange.shade800,
            items: feedback.improvements,
            textDirection: direction,
          ),
          const SizedBox(height: 16),
          ExpandableTextCard(
            title: 'תשובה משופרת לדוגמה',
            icon: Icons.auto_fix_high,
            text: feedback.improvedAnswer,
            textDirection: direction,
            initiallyExpanded: true,
          ),
          const SizedBox(height: 8),
          ExpandableTextCard(
            title: 'התשובה שלכם',
            icon: Icons.notes,
            text: args.answer.text,
            textDirection: direction,
          ),
          const SizedBox(height: 12),
          Text(
            FeedbackTexts.of(args.language).disclaimer,
            textDirection: direction,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ScoreHeader extends StatelessWidget {
  const _ScoreHeader({
    required this.average,
    required this.attemptNo,
    this.previousAverage,
  });

  final double average;
  final int attemptNo;
  final double? previousAverage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final change = previousAverage == null
        ? null
        : ((average - previousAverage!) * 10).round() / 10;
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            ScoreRing(score: average),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ציון התשובה', style: theme.textTheme.titleMedium),
                  Text('מתוך 10 · ניסיון $attemptNo'),
                  if (change != null)
                    Text(
                      change >= 0
                          ? 'שיפור של +${change.toStringAsFixed(1)} מהניסיון הקודם'
                          : 'ירידה של ${change.abs().toStringAsFixed(1)} מהניסיון הקודם',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: change >= 0
                            ? Colors.green.shade800
                            : Colors.orange.shade900,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
