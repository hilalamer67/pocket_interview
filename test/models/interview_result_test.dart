import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/models/answer.dart';
import 'package:pocket_interview/models/interview.dart';
import 'package:pocket_interview/models/interview_result.dart';
import 'package:pocket_interview/models/interview_session.dart';

import '../result_factory.dart';

void main() {
  test('F3-1: overall score leaves skipped questions out', () {
    final r = resultWithScores([8, null, 4]);
    expect(r.overallScore, 6.0);
    expect(r.answeredCount, 2);
    expect(r.skippedCount, 1);
    expect(r.hasAnswers, isTrue);
  });

  test('all skipped: no score, nothing to save', () {
    final r = resultWithScores([null, null]);
    expect(r.overallScore, isNull);
    expect(r.hasAnswers, isFalse);
  });

  test('F3-9: weak questions are those scored 6 or lower', () {
    final r = resultWithScores([9, 6, null, 3, 7]);
    expect(r.weakQuestions.map((q) => q.order), [2, 4]);

    final practice = r.weakPractice(now: DateTime(2026, 12, 12));
    expect(practice.questions.map((q) => q.order), [1, 2]);
    expect(practice.questions.map((q) => q.text), ['שאלה 2', 'שאלה 4']);
    expect(practice.id, isNot(r.id));
    expect(practice.status, InterviewStatus.inProgress);
  });

  test('the latest attempt counts, and every attempt is kept', () {
    final session = InterviewSession(resultWithScores([5, 5]).interview);
    Answer attempt(int score) => Answer(
      questionOrder: session.current.order,
      text: 't',
      attemptNo: session.nextAttemptNo,
      createdAt: DateTime(2026, 12, 11),
      feedback: feedbackOf(score),
    );
    session.addAnswer(attempt(4));
    session.addAnswer(attempt(8));
    session.moveNext();
    session.skipCurrent();

    final r = InterviewResult.fromSession(session);
    expect(r.interview.status, InterviewStatus.completed);
    expect(r.attemptsFor(1), hasLength(2));
    expect(r.overallScore, 8);
    expect(r.skipped, {2});
    expect(r.weakQuestions, isEmpty);
  });

  test('JSON round trip keeps everything', () {
    final r = resultWithScores([7, null, 5]);
    final copy = InterviewResult.fromJson(
      jsonDecode(jsonEncode(r.toJson())) as Map<String, dynamic>,
    );
    expect(copy.toJson(), r.toJson());
    expect(copy.overallScore, r.overallScore);
    expect(copy.skipped, {2});
  });
}
