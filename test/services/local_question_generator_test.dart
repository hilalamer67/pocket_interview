import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/models/interview.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/models/question.dart';
import 'package:pocket_interview/services/local_question_generator.dart';

import '../test_data.dart';

void main() {
  final generator = LocalQuestionGenerator(delay: Duration.zero);

  Future<Interview> build(
    String ad, {
    InterviewType type = InterviewType.mixed,
    int count = 6,
    InterviewLanguage language = InterviewLanguage.he,
  }) async {
    final result = await generator.generate(
      InterviewSettings(
        jobAdText: ad,
        type: type,
        questionCount: count,
        language: language,
      ),
    );
    expect(result.jobDetected, isTrue);
    return result.interview!;
  }

  group('question count (F1-8)', () {
    for (final type in InterviewType.values) {
      for (var n = 3; n <= 10; n++) {
        test('$type gives exactly $n distinct questions', () async {
          final interview = await build(
            TestData.flutterAdHe,
            type: type,
            count: n,
          );
          final texts = interview.questions.map((q) => q.text).toList();
          expect(texts, hasLength(n));
          expect(texts.toSet(), hasLength(n), reason: 'no duplicates');
          expect(
            interview.questions.map((q) => q.order),
            List.generate(n, (i) => i + 1),
          );
        });
      }
    }

    test('professional interview with no skills found still has 10', () async {
      const ad =
          'דרושה מזכירה למשרד עורכי דין. דרישות: ניסיון קודם בעבודה משרדית, '
          'זמינות למשרה מלאה, אחריות וסדר.';
      final interview = await build(
        ad,
        type: InterviewType.professional,
        count: 10,
      );
      expect(interview.questions, hasLength(10));
    });
  });

  group('requirements and title (F1-9, F1-11)', () {
    test('finds Flutter ad requirements in order, at most 5', () async {
      final interview = await build(TestData.flutterAdHe);
      // Flutter appears first, in the title line.
      expect(interview.requirements, [
        'Flutter',
        'לפחות 2 שנות ניסיון',
        'Dart',
        'API וצד שרת',
        'Git',
      ]);
    });

    test('extracts the job title without "דרוש/ה"', () async {
      final interview = await build(TestData.flutterAdHe);
      expect(interview.jobTitle, 'מפתח/ת Flutter לחברת סטארטאפ בתחום הבריאות');
    });

    test('"java" does not match "javascript"', () async {
      const ad =
          'Frontend developer position. Requirements: 3 years experience '
          'with JavaScript and React, teamwork.';
      final interview = await build(ad, language: InterviewLanguage.en);
      expect(interview.requirements, isNot(contains('Java / Kotlin')));
      expect(interview.requirements, contains('JavaScript / TypeScript'));
    });

    test('long titles are cut to 60 characters plus an ellipsis', () {
      final title = LocalQuestionGenerator.extractJobTitle(
        'Hiring: ${'Senior mobile engineer ' * 6}',
      )!;
      expect(title.length, lessThanOrEqualTo(61));
      expect(title, endsWith('…'));
      expect(title, startsWith('Senior'));
    });
  });

  group('interview types (F1-10)', () {
    test('professional starts with questions about found skills', () async {
      final interview = await build(
        TestData.flutterAdHe,
        type: InterviewType.professional,
      );
      expect(
        interview.questions.every(
          (q) => q.category == QuestionCategory.professional,
        ),
        isTrue,
      );
      expect(interview.questions.first.text, contains('Flutter'));
    });

    test('general and mixed open with the intro question', () async {
      for (final type in [InterviewType.general, InterviewType.mixed]) {
        final interview = await build(TestData.flutterAdHe, type: type);
        expect(interview.questions.first.text, startsWith('ספרו קצת על עצמכם'));
        expect(interview.questions.first.text, contains('מפתח/ת Flutter'));
      }
    });

    test('mixed contains both kinds of questions', () async {
      final interview = await build(TestData.flutterAdHe);
      final kinds = interview.questions.map((q) => q.category).toSet();
      // CV questions come only from the AI with a CV (feature 5).
      expect(kinds, {QuestionCategory.general, QuestionCategory.professional});
    });
  });

  group('language (F1-5)', () {
    test('English interview has English questions and labels', () async {
      final interview = await build(
        TestData.serviceAdEn,
        language: InterviewLanguage.en,
      );
      expect(interview.language, InterviewLanguage.en);
      expect(
        interview.questions.first.text,
        'Tell me a little about yourself and what led you to apply for '
        'the Customer Service Representative role.',
      );
      expect(
        interview.questions.any((q) => RegExp('[א-ת]').hasMatch(q.text)),
        isFalse,
        reason: 'no Hebrew in an English interview',
      );
      expect(interview.requirements, contains('Customer service'));
    });
  });

  group('not a job ad (PRD section 09)', () {
    test('a recipe is not detected as a job ad', () async {
      final result = await generator.generate(
        const InterviewSettings(jobAdText: TestData.recipe),
      );
      expect(result.jobDetected, isFalse);
      expect(result.interview, isNull);
    });

    test('forceGeneral builds a general interview anyway', () async {
      final result = await generator.generate(
        const InterviewSettings(
          jobAdText: TestData.recipe,
          type: InterviewType.professional,
        ),
        forceGeneral: true,
      );
      final interview = result.interview!;
      expect(interview.type, InterviewType.general);
      expect(interview.jobTitle, 'ראיון כללי');
      expect(interview.requirements, isEmpty);
      expect(interview.questions.first.text, contains('לתפקיד הזה'));
    });
  });

  test('the same ad and settings give the same questions', () async {
    final a = await build(TestData.flutterAdHe);
    final b = await build(TestData.flutterAdHe);
    expect(a.questions.map((q) => q.text), b.questions.map((q) => q.text));
  });

  test('Interview survives a JSON round trip', () async {
    final interview = await build(TestData.flutterAdHe);
    final copy = Interview.fromJson(
      jsonDecode(jsonEncode(interview.toJson())) as Map<String, dynamic>,
    );
    expect(copy.toJson(), interview.toJson());
  });

  test('ad length limits (FR-2)', () {
    expect(InterviewSettings.isValidAdLength('a' * 49), isFalse);
    expect(InterviewSettings.isValidAdLength('  ${'a' * 49}  '), isFalse);
    expect(InterviewSettings.isValidAdLength('a' * 50), isTrue);
    expect(InterviewSettings.isValidAdLength('a' * 5000), isTrue);
    expect(InterviewSettings.isValidAdLength('a' * 5001), isFalse);
  });
}
