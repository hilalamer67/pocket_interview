import 'package:material_ui/material_ui.dart';

import '../../core/routes/app_routes.dart';
import '../../models/interview.dart';
import '../../models/question.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';
import '../../widgets/screen_placeholder.dart';

/// S4 – the interview. Receives the [Interview] built on S3 as the route's
/// arguments and shows the job, the requirements found and the questions
/// (feature 1, F1-12). Answering is added in feature 2.
class InterviewScreen extends StatelessWidget {
  const InterviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final interview = ModalRoute.of(context)?.settings.arguments as Interview?;
    if (interview == null) return const _MissingInterview();

    final current = interview.questions.first;
    return Scaffold(
      appBar: AppBar(title: Text(interview.jobTitle)),
      body: ResponsiveBody(
        bottom: PrimaryButton(
          label: 'שלח לניתוח',
          onPressed: () => Navigator.pushNamed(context, AppRoutes.feedback),
        ),
        children: [
          if (interview.requirements.isNotEmpty) ...[
            _RequirementsCard(requirements: interview.requirements),
            const SizedBox(height: 16),
          ],
          _QuestionCard(
            question: current,
            total: interview.questions.length,
            textDirection: interview.language.textDirection,
          ),
          const SizedBox(height: 16),
          const ScreenPlaceholder(
            icon: Icons.edit_note,
            title: 'התשובה שלכם',
            description: 'מענה בהקלדה, דילוג על שאלה ושליחה לניתוח.',
            requirements: ['FR-8', 'FR-17'],
          ),
          const SizedBox(height: 8),
          _AllQuestions(
            questions: interview.questions,
            textDirection: interview.language.textDirection,
          ),
        ],
      ),
    );
  }
}

class _RequirementsCard extends StatelessWidget {
  const _RequirementsCard({required this.requirements});

  final List<String> requirements;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('דרישות שזוהו במודעה', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final requirement in requirements)
                  Chip(
                    avatar: const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(requirement),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.total,
    required this.textDirection,
  });

  final Question question;
  final int total;
  final TextDirection textDirection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'שאלה ${question.order} מתוך $total',
                  style: theme.textTheme.labelLarge,
                ),
                const Spacer(),
                _CategoryChip(category: question.category),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: question.order / total),
            const SizedBox(height: 16),
            // English questions read left-to-right even in the Hebrew UI (F1-13).
            Text(
              question.text,
              textDirection: textDirection,
              style: theme.textTheme.titleLarge,
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category});

  final QuestionCategory category;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(category.label),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _AllQuestions extends StatelessWidget {
  const _AllQuestions({required this.questions, required this.textDirection});

  final List<Question> questions;
  final TextDirection textDirection;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: const Icon(Icons.list_alt),
        title: Text('כל השאלות (${questions.length})'),
        children: [
          for (final question in questions)
            ListTile(
              leading: CircleAvatar(child: Text('${question.order}')),
              title: Text(question.text, textDirection: textDirection),
              subtitle: Text(question.category.label),
            ),
        ],
      ),
    );
  }
}

/// Shown if S4 is opened without an interview (e.g. a reloaded web page).
class _MissingInterview extends StatelessWidget {
  const _MissingInterview();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ראיון')),
      body: ResponsiveBody(
        bottom: PrimaryButton(
          label: 'לבית',
          icon: Icons.home_outlined,
          onPressed: () => Navigator.pushNamedAndRemoveUntil(
            context,
            AppRoutes.home,
            (route) => false,
          ),
        ),
        children: const [
          ScreenPlaceholder(
            icon: Icons.search_off,
            title: 'לא נמצא ראיון',
            description: 'צרו ראיון חדש ממסך הבית.',
            requirements: [],
          ),
        ],
      ),
    );
  }
}
