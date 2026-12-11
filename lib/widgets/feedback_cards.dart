import 'package:material_ui/material_ui.dart';

import '../models/answer_feedback.dart';

/// Cards shared by S5 (one answer) and S6 (the whole interview).

/// A score out of 10 inside a ring.
class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.score, this.size = 72});

  final double score;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: score / AnswerFeedback.maxScore,
              strokeWidth: size / 10,
              backgroundColor: theme.colorScheme.surface,
            ),
          ),
          Text(
            score.toStringAsFixed(1),
            style:
                (size >= 60
                        ? theme.textTheme.titleLarge
                        : theme.textTheme.titleSmall)
                    ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class ScoresCard extends StatelessWidget {
  const ScoresCard({super.key, required this.feedback});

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

class BulletCard extends StatelessWidget {
  const BulletCard({
    super.key,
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

class ExpandableTextCard extends StatelessWidget {
  const ExpandableTextCard({
    super.key,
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
