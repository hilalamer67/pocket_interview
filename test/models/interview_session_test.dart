import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/models/answer.dart';
import 'package:pocket_interview/models/answer_feedback.dart';
import 'package:pocket_interview/models/interview.dart';
import 'package:pocket_interview/models/interview_session.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/models/question.dart';

Interview _interview(int questions) => Interview(
  id: '1',
  jobTitle: 'Test',
  jobAdText: 'ad',
  type: InterviewType.mixed,
  language: InterviewLanguage.he,
  requirements: const [],
  questions: [
    for (var i = 1; i <= questions; i++)
      Question(order: i, text: 'Q$i', category: QuestionCategory.general),
  ],
  createdAt: DateTime(2026, 12, 11),
);

/// An answer whose four scores are all [score], so its average is [score].
Answer _answer(InterviewSession s, int score) => Answer(
  questionOrder: s.current.order,
  text: 'answer',
  attemptNo: s.nextAttemptNo,
  createdAt: DateTime(2026, 12, 11),
  feedback: AnswerFeedback(
    contentScore: score,
    structureScore: score,
    clarityScore: score,
    languageScore: score,
    strengths: const ['a', 'b'],
    improvements: const ['c', 'd'],
    improvedAnswer: 'x',
  ),
);

void main() {
  test('starts at question 1 with nothing answered', () {
    final s = InterviewSession(_interview(3));
    expect(s.current.order, 1);
    expect(s.isLast, isFalse);
    expect(s.overallScore, isNull);
    expect(s.hasProgress, isFalse);
  });

  test('FR-8: skipped questions are left out of the overall score', () {
    final s = InterviewSession(_interview(3));
    s.addAnswer(_answer(s, 8));
    s.moveNext();
    s.skipCurrent(); // question 2
    s.moveNext();
    s.addAnswer(_answer(s, 4));

    expect(s.isSkipped(2), isTrue);
    expect(s.answeredCount, 2);
    expect(s.skippedCount, 1);
    expect(s.overallScore, 6.0); // (8 + 4) / 2, not (8 + 0 + 4) / 3
  });

  test('retries are kept; the latest attempt counts', () {
    final s = InterviewSession(_interview(2));
    s.addAnswer(_answer(s, 5));
    expect(s.nextAttemptNo, 2);
    s.addAnswer(_answer(s, 7));

    expect(s.attemptsFor(1).map((a) => a.attemptNo), [1, 2]);
    expect(s.latestFor(1)!.feedback.average, 7);
    expect(s.overallScore, 7);
  });

  test('an answered question cannot be marked skipped', () {
    final s = InterviewSession(_interview(2));
    s.addAnswer(_answer(s, 6));
    s.skipCurrent();
    expect(s.isSkipped(1), isFalse);
  });

  test('moveNext stops at the last question', () {
    final s = InterviewSession(_interview(2));
    s.moveNext();
    expect(s.isLast, isTrue);
    s.moveNext();
    expect(s.current.order, 2);
  });
}
