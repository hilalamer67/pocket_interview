import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/models/answer_feedback.dart';
import 'package:pocket_interview/models/interview.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/models/question.dart';
import 'package:pocket_interview/services/answer_analyzer.dart';
import 'package:pocket_interview/services/local_answer_analyzer.dart';
import 'package:pocket_interview/services/local_question_generator.dart';

import '../test_data.dart';

void main() {
  final analyzer = LocalAnswerAnalyzer(delay: Duration.zero);
  late Interview he;
  late Interview en;

  /// Q1 is the general intro, Q2 the professional Flutter question.
  late Question intro;
  late Question flutterQuestion;

  setUpAll(() async {
    final generator = LocalQuestionGenerator(delay: Duration.zero);
    he = (await generator.generate(
      const InterviewSettings(jobAdText: TestData.flutterAdHe),
    )).interview!;
    en = (await generator.generate(
      const InterviewSettings(
        jobAdText: TestData.serviceAdEn,
        language: InterviewLanguage.en,
      ),
    )).interview!;
    intro = he.questions[0];
    flutterQuestion = he.questions[1];
    expect(flutterQuestion.category, QuestionCategory.professional);
    expect(flutterQuestion.text, contains('Flutter'));
  });

  Future<AnswerFeedback> analyze(
    String answer, {
    Question? question,
    Interview? interview,
  }) => analyzer.analyze(
    interview: interview ?? he,
    question: question ?? flutterQuestion,
    answer: answer,
  );

  group('FR-7 shape', () {
    for (final (name, answer) in [
      ('good', TestData.goodAnswerHe),
      ('fillers', TestData.fillerAnswerHe),
      ('off topic', TestData.offTopicHe),
    ]) {
      test(
        '$name answer: 4 scores in 1–10, 2 strengths, 2 improvements',
        () async {
          final f = await analyze(answer);
          for (final score in [
            f.contentScore,
            f.structureScore,
            f.clarityScore,
            f.languageScore,
          ]) {
            expect(score, inInclusiveRange(1, 10));
          }
          expect(f.strengths, hasLength(2));
          expect(f.improvements, hasLength(2));
          expect(f.strengths.toSet(), hasLength(2));
          expect(f.improvements.toSet(), hasLength(2));
          expect(f.improvedAnswer, isNotEmpty);
        },
      );
    }
  });

  test('a good STAR answer scores higher than a weak one', () async {
    final good = await analyze(TestData.goodAnswerHe);
    final fillers = await analyze(TestData.fillerAnswerHe);
    final offTopic = await analyze(TestData.offTopicHe);
    expect(good.average, greaterThanOrEqualTo(8));
    expect(fillers.average, lessThan(good.average - 3));
    expect(offTopic.average, lessThan(good.average - 3));
  });

  test(
    'STAR: all four parts found and placed in the improved answer',
    () async {
      final f = await analyze(TestData.goodAnswerHe);
      expect(f.structureScore, 10);
      expect(f.improvedAnswer, startsWith('מצב: בפרויקט הגמר שלי'));
      expect(f.improvedAnswer, contains('משימה: המשימה שלי'));
      expect(f.improvedAnswer, contains('תוצאה: בסוף הצלחנו'));
      expect(f.improvedAnswer, isNot(contains('[')), reason: 'nothing missing');
    },
  );

  test(
    'fillers are named in an improvement and removed from the sample',
    () async {
      final f = await analyze(TestData.fillerAnswerHe);
      expect(f.languageScore, lessThanOrEqualTo(3));
      expect(
        f.improvements,
        contains('הורידו מילות מילוי: "כאילו", "בעצם", "כזה".'),
      );
      expect(f.improvedAnswer, isNot(contains('כאילו')));
      expect(f.improvedAnswer, contains('[מה השתנה בזכותכם?'));
    },
  );

  test('an off-topic answer to a professional question is flagged', () async {
    final f = await analyze(TestData.offTopicHe);
    expect(f.contentScore, lessThanOrEqualTo(3));
    expect(
      f.improvements.first,
      'התשובה לא עונה ישירות על השאלה. פתחו במשפט שעונה עליה, ואז הרחיבו.',
    );
  });

  test('short answers cannot get top clarity and language marks', () async {
    final f = await analyze(TestData.offTopicHe);
    expect(f.clarityScore, lessThanOrEqualTo(7));
    expect(f.languageScore, lessThanOrEqualTo(8));
  });

  test('does not suggest a job term the answer already uses', () async {
    final f = await analyze(TestData.goodAnswerHe);
    expect(f.improvements.join(), isNot(contains('"Flutter"')));
  });

  test('the intro question gets a today / experience / why template', () async {
    final f = await analyze(TestData.goodAnswerHe, question: intro);
    expect(f.improvedAnswer, startsWith('היום: '));
    expect(f.improvedAnswer, contains('ניסיון רלוונטי: '));
    expect(f.improvedAnswer, contains('למה המשרה הזו: '));
  });

  test('English interview gets English feedback', () async {
    final f = await analyzer.analyze(
      interview: en,
      question: en.questions[1],
      answer: TestData.goodAnswerEn,
    );
    expect(f.structureScore, 10);
    expect(f.improvedAnswer, startsWith('Situation: In my last job'));
    expect(f.improvedAnswer, contains('Result: As a result'));
    final hebrew = RegExp('[א-ת]');
    expect([...f.strengths, ...f.improvements].any(hebrew.hasMatch), isFalse);
  });

  test('under 5 words is rejected', () async {
    expect(AnswerAnalyzer.countWords('  אחת  שתיים שלוש ארבע '), 4);
    await expectLater(
      analyze('אחת שתיים שלוש ארבע'),
      throwsA(isA<AnswerTooShortException>()),
    );
  });

  test('same answer, same feedback; JSON round trip keeps it', () async {
    final a = await analyze(TestData.goodAnswerHe);
    final b = await analyze(TestData.goodAnswerHe);
    expect(a.toJson(), b.toJson());
    final copy = AnswerFeedback.fromJson(
      jsonDecode(jsonEncode(a.toJson())) as Map<String, dynamic>,
    );
    expect(copy.toJson(), a.toJson());
    expect(copy.average, a.average);
  });

  test('scores outside 1–10 are clamped', () {
    final f = AnswerFeedback(
      contentScore: 14,
      structureScore: 0,
      clarityScore: -3,
      languageScore: 7,
      strengths: const ['a', 'b'],
      improvements: const ['c', 'd'],
      improvedAnswer: 'x',
    );
    expect(
      [f.contentScore, f.structureScore, f.clarityScore, f.languageScore],
      [10, 1, 1, 7],
    );
    expect(f.average, 4.8);
  });
}
