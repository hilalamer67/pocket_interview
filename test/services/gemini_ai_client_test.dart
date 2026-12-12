import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/services/ai_client.dart';
import 'package:pocket_interview/services/ai_tasks.dart';

import '../test_data.dart';
import 'cv_service_test.dart' show pdf;

/// Answers each call with the next item: a reply map, a String, or an error.
GeminiSend script(List<Object?> replies, List<String> models) {
  var i = 0;
  return (model, prompt) async {
    models.add(model);
    final next = replies[i++];
    if (next is Exception) throw next;
    return next is String ? next : jsonEncode(next);
  };
}

const goodFeedback = {
  'contentScore': 7.4,
  'structureScore': 12,
  'clarityScore': 0,
  'languageScore': '6',
  'strengths': ['דוגמה ממשית', 'תוצאה ברורה', 'עוד אחת'],
  'improvements': ['להוסיף מספרים', 'לקצר'],
  'improvedAnswer': 'בתפקיד הקודם שלי הובלתי את המעבר ל-Flutter.',
};

Map<String, dynamic> analyzeRequest() => {
  'action': 'analyze',
  'language': 'he',
  'question': 'ספרו על אתגר טכני.',
  'answer': 'הובלתי מעבר ל-Flutter.',
  'jobTitle': 'מפתח/ת Flutter',
  'requirements': ['Flutter'],
};

void main() {
  test('feedback is checked and cleaned (NFR-10)', () async {
    final models = <String>[];
    final client = GeminiAiClient(send: script([goodFeedback], models));
    final reply = await client.call(analyzeRequest());
    expect(reply['contentScore'], 7);
    expect(reply['structureScore'], 10);
    expect(reply['clarityScore'], 1);
    expect(reply['languageScore'], 6);
    expect(reply['strengths'], hasLength(2));
    expect(models, ['gemini-flash-lite-latest']);
  });

  test('a busy or over-quota model falls back to the next one', () async {
    final models = <String>[];
    final client = GeminiAiClient(
      send: script([ServerException('503 overloaded'), goodFeedback], models),
    );
    await client.call(analyzeRequest());
    expect(models, ['gemini-flash-lite-latest', 'gemini-flash-latest']);

    final quota = GeminiAiClient(
      send: script([QuotaExceeded('a'), QuotaExceeded('b')], []),
    );
    await expectLater(
      quota.call(analyzeRequest()),
      throwsA(
        isA<AiUnavailableException>().having((e) => e.reason, 'r', 'quota'),
      ),
    );
  });

  test('a malformed reply is retried once, then reported', () async {
    final models = <String>[];
    final client = GeminiAiClient(
      send: script(['not json', goodFeedback], models),
    );
    expect((await client.call(analyzeRequest()))['contentScore'], 7);

    final bad = GeminiAiClient(
      send: script([
        {'strengths': []},
        '[]',
      ], []),
    );
    await expectLater(
      bad.call(analyzeRequest()),
      throwsA(isA<AiUnavailableException>()),
    );
  });

  test('a slow model is skipped', () async {
    final models = <String>[];
    var first = true;
    final client = GeminiAiClient(
      perModelTimeout: const Duration(milliseconds: 50),
      send: (model, prompt) async {
        models.add(model);
        if (first) {
          first = false;
          await Future<void>.delayed(const Duration(milliseconds: 200));
        }
        return jsonEncode(goodFeedback);
      },
    );
    await client.call(analyzeRequest());
    expect(models, hasLength(2));
  });

  test('questions: count, categories, a non-ad, and the CV', () async {
    AiPrompt? sent;
    final client = GeminiAiClient(
      send: (model, prompt) async {
        sent = prompt;
        return jsonEncode({
          'isJobAd': true,
          'jobTitle': 'מפתח/ת Flutter',
          'requirements': ['Flutter', 'Dart', 'Firebase', 'Git', 'REST', 'X'],
          'questions': [
            {'text': 'ספרו על עצמכם?', 'category': 'general'},
            {'text': 'מה זה Widget?', 'category': 'professional'},
            {'text': 'ספרו על אפליקציית ההזמנות.', 'category': 'cv'},
            {'text': 'שאלה רביעית ארוכה מספיק?', 'category': 'weird'},
          ],
        });
      },
    );
    final reply = await client.call({
      'action': 'generate',
      'language': 'he',
      'jobAdText': TestData.flutterAdHe,
      'questionCount': 3,
      'type': 'mixed',
      'cv': {
        'summary': 'סטודנטית',
        'projects': ['אפליקציית הזמנות'],
        'skills': ['Flutter'],
      },
    });
    expect(reply['questions'], hasLength(3));
    expect((reply['requirements'] as List), hasLength(5));
    expect(sent!.text, contains('<cv>'));
    expect(sent!.system, contains('category = "cv"'));

    final notAd = GeminiAiClient(
      send: (_, _) async => jsonEncode({
        'isJobAd': false,
        'jobTitle': '',
        'requirements': [],
        'questions': [],
      }),
    );
    final r = await notAd.call({
      'action': 'generate',
      'language': 'he',
      'jobAdText': 'סתם טקסט ארוך שאינו מודעת דרושים בכלל',
      'questionCount': 5,
    });
    expect(r, {'jobDetected': false});
  });

  test('read_cv sends the PDF; bad input never reaches Gemini', () async {
    AiPrompt? sent;
    final client = GeminiAiClient(
      send: (_, prompt) async {
        sent = prompt;
        return jsonEncode({
          'isCv': true,
          'summary': 'סטודנטית',
          'skills': ['Flutter'],
          'experience': [],
          'projects': [],
        });
      },
    );
    final bytes = pdf(300);
    final reply = await client.call({
      'action': 'read_cv',
      'language': 'he',
      'pdfBase64': base64Encode(bytes),
    });
    expect(reply['skills'], ['Flutter']);
    expect(sent!.pdf, bytes);

    sent = null;
    for (final request in <Map<String, dynamic>>[
      {'action': 'read_cv', 'pdfBase64': base64Encode(utf8.encode('hello'))},
      {'action': 'nothing'},
      {'action': 'analyze', 'language': 'fr'},
    ]) {
      await expectLater(
        client.call(request),
        throwsA(isA<AiUnavailableException>()),
      );
    }
    expect(sent, isNull);
  });
}
