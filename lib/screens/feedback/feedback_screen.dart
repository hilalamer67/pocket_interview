import 'package:material_ui/material_ui.dart';

import '../../models/answer.dart';
import '../../models/answer_feedback.dart';
import '../../models/interview_settings.dart';
import '../../models/question.dart';
import '../../services/feedback_texts.dart';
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
          _ScoreHeader(
            average: feedback.average,
            attemptNo: args.answer.attemptNo,
            previousAverage: args.previousAverage,
          ),
          const SizedBox(height: 16),
          _ScoresCard(feedback: feedback),
          const SizedBox(height: 16),
          _ListCard(
            title: 'מה היה טוב',
            icon: Icons.check_circle,
            color: Colors.green.shade700,
            items: feedback.strengths,
            textDirection: direction,
          ),
          const SizedBox(height: 16),
          _ListCard(
            title: 'מה לשפר',
            icon: Icons.lightbulb,
            color: Colors.orange.shade800,
            items: feedback.improvements,
            textDirection: direction,
          ),
          const SizedBox(height: 16),
          _TextCard(
            title: 'תשובה משופרת לדוגמה',
            icon: Icons.auto_fix_high,
            text: feedback.improvedAnswer,
            textDirection: direction,
            initiallyExpanded: true,
          ),
          const SizedBox(height: 8),
          _TextCard(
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
            SizedBox.square(
              dimension: 72,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: average / AnswerFeedback.maxScore,
                      strokeWidth: 7,
                      backgroundColor: theme.colorScheme.surface,
                    ),
                  ),
                  Text(
                    average.toStringAsFixed(1),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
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

class _ScoresCard extends StatelessWidget {
  const _ScoresCard({required this.feedback});

  final AnswerFeedback feedback;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('תוכן', feedback.contentScore),
      ('מבנה', feedback.structureScore),
      ('בהירות', feedback.clarityScore),
      ('שפה ומילות מילוי', feedback.languageScore),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (final (label, score) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(width: 130, child: Text(label)),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: score / AnswerFeedback.maxScore,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    SizedBox(
                      width: 36,
                      child: Text(
                        '$score',
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontWeight: FontWeight.bold),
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

class _ListCard extends StatelessWidget {
  const _ListCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
    required this.textDirection,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;
  final TextDirection textDirection;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, color: color, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(item, textDirection: textDirection)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TextCard extends StatelessWidget {
  const _TextCard({
    required this.title,
    required this.icon,
    required this.text,
    required this.textDirection,
    this.initiallyExpanded = false,
  });

  final String title;
  final IconData icon;
  final String text;
  final TextDirection textDirection;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: Icon(icon),
        title: Text(title),
        initiallyExpanded: initiallyExpanded,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedAlignment: AlignmentDirectional.centerStart,
        children: [
          SelectableText(
            text,
            textDirection: textDirection,
            style: const TextStyle(height: 1.5),
          ),
        ],
      ),
    );
  }
}
