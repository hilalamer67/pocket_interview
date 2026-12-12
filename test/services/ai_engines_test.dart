import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/models/question.dart';
import 'package:pocket_interview/services/ai_client.dart';
import 'package:pocket_interview/services/ai_engines.dart';
import 'package:pocket_interview/services/answer_analyzer.dart';
import 'package:pocket_interview/services/local_answer_analyzer.dart';
import 'package:pocket_interview/services/local_question_generator.dart';

import '../test_data.dart';

/// The server function, answering with whatever the test sets.
class FakeAiClient implements AiClient {
  FakeAiClient(this.reply);

  Map<String, dynamic>? reply;
  final List<Map<String, dynamic>> requests = [];

  @override
  Future<Map<String, dynamic>> call(Map<String, dynamic> request) async {
    requests.add(request);
    final r = reply;
    if (r == null) throw const AiUnavailableException('offline');
    return r;
  }
}

Map<String, dynamic> questionsReply({int count = 4}) => {
  'jobDetected': true,
  'type': 'mixed',
  'jobTitle': 'מפתח/ת Flutter',
  'requirements': ['Flutter', 'Dart', ' ', 'REST API'],
  'questions': [
    for (var i = 0; i < count; i++)
      {
        'text': 'שאלה מספר ${i + 1} על הפרויקטים שלך?',
        'category': i.isEven ? 'general' : 'professional',
      },
  ],
};

const feedbackReply = {
  'contentScore': 8,
  'structureScore': 7.6,
  'clarityScore': 14, // outside 1–10: clamped
  'languageScore': 6,
  'strengths': ['דוגמה ממשית', 'תוצאה ברורה', 'עוד אחת'],
  'improvements': ['הוסיפו מספרים', 'קצרו את הפתיחה'],
  'improvedAnswer': 'בפרויקט הגמר בניתי אפליקציה ב-Flutter...',
};

void main() {
  const settings = InterviewSettings(
    jobAdText: TestData.flutterAdHe,
    questionCount: 3,
  );
  final local = LocalQuestionGenerator(delay: Duration.zero);

  group('questions', () {
    test('builds the interview from the AI reply', () async {
      final client = FakeAiClient(questionsReply());
      final result = await AiQuestionGenerator(
        client,
        fallback: local,
      ).generate(settings);
      final interview = result.interview!;
      expect(client.requests.single['action'], 'generate');
      expect(client.requests.single['language'], 'he');
      expect(interview.jobTitle, 'מפתח/ת Flutter');
      expect(interview.requirements, ['Flutter', 'Dart', 'REST API']);
      // Never more than asked for, numbered from 1.
      expect(interview.questions.map((q) => q.order), [1, 2, 3]);
      expect(interview.questions[1].category, QuestionCategory.professional);
    });

    test('"not a job ad" from the AI is passed on', () async {
      final result = await AiQuestionGenerator(
        FakeAiClient({'jobDetected': false}),
        fallback: local,
      ).generate(settings);
      expect(result.jobDetected, isFalse);
    });

    test('NFR-10: a broken reply falls back to the device', () async {
      for (final bad in <Map<String, dynamic>>[
        {'jobDetected': true, 'questions': 'oops'},
        questionsReply(count: 2), // too few
        {'jobDetected': true},
      ]) {
        final result = await AiQuestionGenerator(
          FakeAiClient(bad),
          fallback: local,
        ).generate(settings);
        expect(result.interview!.questions, hasLength(3), reason: '$bad');
      }
    });

    test('NFR-12: offline, the device builds the interview', () async {
      final result = await AiQuestionGenerator(
        FakeAiClient(null),
        fallback: local,
      ).generate(settings);
      expect(result.interview!.questions, hasLength(3));
      // The screen tells the user the AI was not used.
      expect(result.usedBackup, isTrue);
      expect(result.backupCause, isNotEmpty);
    });

    test('an AI interview is not marked as backup', () async {
      final result = await AiQuestionGenerator(
        FakeAiClient(questionsReply()),
        fallback: local,
      ).generate(settings);
      expect(result.usedBackup, isFalse);
    });
  });

  group('feedback', () {
    late final interview = local.generate(settings).then((r) => r.interview!);

    test('uses the AI scores and texts, checked', () async {
      final i = await interview;
      final client = FakeAiClient(feedbackReply);
      final feedback =
          await AiAnswerAnalyzer(
            client,
            fallback: LocalAnswerAnalyzer(delay: Duration.zero),
          ).analyze(
            interview: i,
            question: i.questions.first,
            answer: TestData.goodAnswerHe,
          );
      expect(client.requests.single['question'], i.questions.first.text);
      expect(client.requests.single['jobTitle'], i.jobTitle);
      expect(feedback.contentScore, 8);
      expect(feedback.structureScore, 8);
      expect(feedback.clarityScore, 10);
      expect(feedback.strengths, ['דוגמה ממשית', 'תוצאה ברורה']);
      expect(feedback.improvements, hasLength(2));
    });

    test('a short answer is refused before calling the server', () async {
      final i = await interview;
      final client = FakeAiClient(feedbackReply);
      await expectLater(
        AiAnswerAnalyzer(
          client,
        ).analyze(interview: i, question: i.questions.first, answer: 'קצר מדי'),
        throwsA(isA<AnswerTooShortException>()),
      );
      expect(client.requests, isEmpty);
    });

    test(
      'NFR-10: broken or missing feedback falls back to the device',
      () async {
        final i = await interview;
        for (final bad in <Map<String, dynamic>?>[
          null,
          {
            ...feedbackReply,
            'strengths': ['רק אחת'],
          },
          {...feedbackReply, 'contentScore': 'high'},
          {...feedbackReply, 'improvedAnswer': ''},
        ]) {
          final feedback =
              await AiAnswerAnalyzer(
                FakeAiClient(bad),
                fallback: LocalAnswerAnalyzer(delay: Duration.zero),
              ).analyze(
                interview: i,
                question: i.questions.first,
                answer: TestData.goodAnswerHe,
              );
          expect(feedback.strengths, hasLength(2), reason: '$bad');
          expect(feedback.strengths.first, isNot('רק אחת'));
        }
      },
    );
  });

  test('tests and signed-out users get the on-device engines', () {
    expect(SupabaseAiClient.isAvailable, isFalse);
    expect(AiEngines.questionGenerator(), isA<LocalQuestionGenerator>());
    expect(AiEngines.answerAnalyzer(), isA<LocalAnswerAnalyzer>());
  });
}
