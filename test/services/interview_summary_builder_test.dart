import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/models/answer.dart';
import 'package:pocket_interview/models/answer_feedback.dart';
import 'package:pocket_interview/models/interview_result.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/services/interview_summary_builder.dart';

import '../result_factory.dart';

/// [base] with its answers' feedback replaced by [feedback], in order.
InterviewResult withFeedback(
  InterviewResult base,
  List<({List<String> s, List<String> i, int score})> feedback,
) => InterviewResult(
  interview: base.interview,
  answers: [
    for (var n = 0; n < feedback.length; n++)
      Answer(
        questionOrder: n + 1,
        text: 't',
        attemptNo: 1,
        createdAt: base.completedAt,
        feedback: feedbackOf(
          feedback[n].score,
          strengths: feedback[n].s,
          improvements: feedback[n].i,
        ),
      ),
  ],
  skipped: const {},
  completedAt: base.completedAt,
);

void main() {
  test('FR-9: exactly 3 strengths and 3 improvements', () {
    final summary = InterviewSummaryBuilder.build(resultWithScores([7, 5, 9]));
    expect(summary.strengths, hasLength(3));
    expect(summary.improvements, hasLength(3));
    expect(summary.strengths.toSet(), hasLength(3));
  });

  test('messages in more answers come first', () {
    final r = withFeedback(resultWithScores([0, 0, 0]), [
      (s: ['A', 'B'], i: ['X', 'Y'], score: 7),
      (s: ['B', 'C'], i: ['Y', 'Z'], score: 7),
      (s: ['B', 'D'], i: ['Y', 'X'], score: 7),
    ]);
    final summary = InterviewSummaryBuilder.build(r);
    expect(summary.strengths, ['B', 'A', 'C']);
    expect(summary.improvements, ['Y', 'X', 'Z']);
  });

  test('one answer: filled in from the best and worst criteria', () {
    final base = resultWithScores([0]);
    final r = InterviewResult(
      interview: base.interview,
      answers: [
        Answer(
          questionOrder: 1,
          text: 't',
          attemptNo: 1,
          createdAt: base.completedAt,
          feedback: AnswerFeedback(
            contentScore: 9,
            structureScore: 4,
            clarityScore: 7,
            languageScore: 3,
            strengths: const ['A', 'B'],
            improvements: const ['X', 'Y'],
            improvedAnswer: 'x',
          ),
        ),
      ],
      skipped: const {},
      completedAt: base.completedAt,
    );
    final summary = InterviewSummaryBuilder.build(r);
    expect(summary.strengths.last, 'החוזקה הבולטת שלכם: תוכן (ממוצע 9.0).');
    expect(
      summary.improvements.last,
      'כדאי לחזק את השפה ומילות מילוי (ממוצע 3.0).',
    );
  });

  test('English interview gets an English summary', () {
    final summary = InterviewSummaryBuilder.build(
      resultWithScores([6], language: InterviewLanguage.en),
    );
    expect(summary.strengths.last, startsWith('Your strongest area:'));
    expect(summary.improvements.last, startsWith('Work on your'));
  });

  test('nothing answered: empty summary', () {
    final summary = InterviewSummaryBuilder.build(resultWithScores([null]));
    expect(summary.strengths, isEmpty);
    expect(summary.improvements, isEmpty);
  });
}
