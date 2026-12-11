import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../models/answer.dart';
import '../../models/interview_result.dart';
import '../../models/question.dart';
import '../../services/feedback_texts.dart';
import '../../services/interview_summary_builder.dart';
import '../../widgets/feedback_cards.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';
import '../../widgets/screen_placeholder.dart';

/// Everything S6 needs, passed as the route's arguments.
class SummaryArgs {
  const SummaryArgs({
    required this.result,
    this.fromHistory = false,
    this.saveFailed = false,
  });

  final InterviewResult result;

  /// Opened from S7 or S2 (Back returns there) rather than at the end of S4.
  final bool fromHistory;
  final bool saveFailed;
}

/// S6 – interview summary (feature 3: FR-9, FR-14).
class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  /// Home becomes the only screen, even when S6 was reached from a deep
  /// link on the web and home was never in the stack.
  void _goHome(BuildContext context) => Navigator.pushNamedAndRemoveUntil(
    context,
    AppRoutes.home,
    (route) => false,
  );

  /// FR-14: home, then the practice interview on top (so Back leads home).
  void _practiceWeak(BuildContext context, InterviewResult result) {
    Navigator.of(context)
      ..pushNamedAndRemoveUntil(AppRoutes.home, (route) => false)
      ..pushNamed(AppRoutes.interview, arguments: result.weakPractice());
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments as SummaryArgs?;
    final result = args?.result;
    final fromHistory = args?.fromHistory ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('סיכום הראיון'),
        // At the end of an interview, leaving goes home, not back to S4.
        automaticallyImplyLeading: fromHistory,
      ),
      body: ResponsiveBody(
        bottom: fromHistory
            ? null
            : PrimaryButton(
                label: 'לבית',
                icon: Icons.home_outlined,
                onPressed: () => _goHome(context),
              ),
        children: [
          if (result == null || !result.hasAnswers)
            const ScreenPlaceholder(
              icon: Icons.skip_next,
              title: 'לא נענו שאלות בראיון הזה',
              description:
                  'דילגתם על כל השאלות, ולכן אין ציון והראיון לא נשמר. '
                  'נסו ראיון חדש ממסך הבית.',
              requirements: [],
            )
          else
            ..._summary(context, args!, result),
        ],
      ),
    );
  }

  List<Widget> _summary(
    BuildContext context,
    SummaryArgs args,
    InterviewResult result,
  ) {
    final summary = InterviewSummaryBuilder.build(result);
    final direction = result.interview.language.textDirection;
    final weak = result.weakQuestions;
    return [
      if (args.saveFailed) ...[
        const _SaveFailedBanner(),
        const SizedBox(height: 12),
      ],
      _ResultHeader(result: result),
      const SizedBox(height: 16),
      BulletCard(
        title: 'חוזקות',
        icon: Icons.check_circle,
        color: Colors.green.shade700,
        items: summary.strengths,
        textDirection: direction,
      ),
      const SizedBox(height: 16),
      BulletCard(
        title: 'נקודות לשיפור',
        icon: Icons.lightbulb,
        color: Colors.orange.shade800,
        items: summary.improvements,
        textDirection: direction,
      ),
      const SizedBox(height: 16),
      if (weak.isNotEmpty) ...[
        OutlinedButton.icon(
          onPressed: () => _practiceWeak(context, result),
          icon: const Icon(Icons.fitness_center),
          label: Text('תרגלו שוב את החלשות (${weak.length})'),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: Text(
            'ראיון חדש רק עם השאלות שקיבלו '
            '${InterviewResult.weakScore.toStringAsFixed(0)} ומטה.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
      Text('כל השאלות', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      for (final question in result.interview.questions)
        _QuestionResult(
          result: result,
          question: question,
          textDirection: direction,
        ),
      const SizedBox(height: 12),
      Text(
        FeedbackTexts.of(result.interview.language).disclaimer,
        textDirection: direction,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ];
  }
}

class _SaveFailedBanner extends StatelessWidget {
  const _SaveFailedBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: ListTile(
        leading: Icon(Icons.error_outline, color: scheme.onErrorContainer),
        title: Text(
          'לא הצלחנו לשמור את הראיון',
          style: TextStyle(color: scheme.onErrorContainer),
        ),
      ),
    );
  }
}

class _ResultHeader extends StatelessWidget {
  const _ResultHeader({required this.result});

  final InterviewResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            ScoreRing(score: result.overallScore!, size: 80),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ציון כללי', style: theme.textTheme.titleMedium),
                  Text(
                    result.interview.jobTitle,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(formatDate(result.completedAt)),
                  Text(
                    'נענו ${result.answeredCount} מתוך '
                    '${result.interview.questions.length}'
                    '${result.skippedCount > 0 ? ' · דולגו ${result.skippedCount}' : ''}',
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

/// One question: its score (or "דולגה"); opens the latest answer.
class _QuestionResult extends StatelessWidget {
  const _QuestionResult({
    required this.result,
    required this.question,
    required this.textDirection,
  });

  final InterviewResult result;
  final Question question;
  final TextDirection textDirection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final attempts = result.attemptsFor(question.order);
    final latest = attempts.isEmpty ? null : attempts.last;
    final title = Text(question.text, textDirection: textDirection);
    final leading = CircleAvatar(child: Text('${question.order}'));

    if (latest == null) {
      return Card(
        child: ListTile(
          leading: leading,
          title: title,
          subtitle: Text(
            result.skipped.contains(question.order) ? 'דולגה' : 'לא נענתה',
          ),
        ),
      );
    }

    final score = latest.feedback.average;
    final isWeak = score <= InterviewResult.weakScore;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: leading,
        title: title,
        subtitle: Text(
          'ציון ${score.toStringAsFixed(1)}'
          '${attempts.length > 1 ? ' · ${attempts.length} ניסיונות' : ''}'
          '${latest.inputMode == AnswerInputMode.voice ? ' · בקול' : ''}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isWeak ? Colors.orange.shade900 : Colors.green.shade800,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('התשובה שלכם', style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          SelectableText(latest.text, textDirection: textDirection),
          const SizedBox(height: 12),
          Text('תשובה משופרת לדוגמה', style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          SelectableText(
            latest.feedback.improvedAnswer,
            textDirection: textDirection,
            style: const TextStyle(height: 1.5),
          ),
        ],
      ),
    );
  }
}
