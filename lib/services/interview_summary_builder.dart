import '../models/answer_feedback.dart';
import '../models/interview_result.dart';
import 'feedback_texts.dart';

/// The interview-wide strengths and improvements shown on S6 (FR-9).
class InterviewSummary {
  const InterviewSummary({required this.strengths, required this.improvements});

  final List<String> strengths;
  final List<String> improvements;
}

/// Builds [InterviewSummary] from the feedback every answer already got
/// (feature 3, section 4). Runs on the device; a language model can replace
/// it later with the same output.
class InterviewSummaryBuilder {
  const InterviewSummaryBuilder._();

  static const int itemCount = 3;

  static InterviewSummary build(InterviewResult result) {
    final latest = result.latestAnswers;
    if (latest.isEmpty) {
      return const InterviewSummary(strengths: [], improvements: []);
    }
    final texts = FeedbackTexts.of(result.interview.language);
    final feedback = [for (final a in latest) a.feedback];
    final averages = _criterionAverages(feedback);

    // Criteria from best to worst; on a tie, content comes first.
    final byScore = List.generate(4, (i) => i)
      ..sort((a, b) {
        final byAverage = averages[b].compareTo(averages[a]);
        return byAverage != 0 ? byAverage : a - b;
      });

    final strengths = _mostCommon([for (final f in feedback) f.strengths]);
    for (final i in byScore) {
      if (strengths.length >= itemCount) break;
      strengths.add(
        texts.strongCriterion(texts.criterionNames[i], averages[i]),
      );
    }

    final improvements = _mostCommon([
      for (final f in feedback) f.improvements,
    ]);
    for (final i in byScore.reversed) {
      if (improvements.length >= itemCount) break;
      improvements.add(
        texts.weakCriterion(texts.criterionNames[i], averages[i]),
      );
    }

    return InterviewSummary(
      strengths: strengths.take(itemCount).toList(),
      improvements: improvements.take(itemCount).toList(),
    );
  }

  /// Content, structure, clarity, language averages, one decimal each.
  static List<double> _criterionAverages(List<AnswerFeedback> feedback) {
    double mean(int Function(AnswerFeedback) score) {
      final sum = feedback.fold<int>(0, (s, f) => s + score(f));
      return (sum / feedback.length * 10).round() / 10;
    }

    return [
      mean((f) => f.contentScore),
      mean((f) => f.structureScore),
      mean((f) => f.clarityScore),
      mean((f) => f.languageScore),
    ];
  }

  /// Distinct messages, the ones in the most answers first; ties keep the
  /// order they first appeared in. Up to [itemCount].
  static List<String> _mostCommon(List<List<String>> perAnswer) {
    final counts = <String, int>{};
    for (final messages in perAnswer) {
      for (final m in messages.toSet()) {
        counts[m] = (counts[m] ?? 0) + 1;
      }
    }
    final order = counts.keys.toList();
    final ranked = [...order]
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : order.indexOf(a) - order.indexOf(b);
      });
    return ranked.take(itemCount).toList();
  }
}
