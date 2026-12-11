import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_interview/models/cv_profile.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/models/question.dart';
import 'package:pocket_interview/services/ai_engines.dart';
import 'package:pocket_interview/services/cv_service.dart';
import 'package:pocket_interview/state/cv_store.dart';

import '../test_data.dart';
import 'ai_engines_test.dart' show FakeAiClient;

Uint8List pdf(int size) {
  final bytes = Uint8List(size);
  bytes.setAll(0, ascii.encode('%PDF-1.7'));
  return bytes;
}

const cvReply = {
  'isCv': true,
  'summary': 'סטודנטית למדעי המחשב, שנה ג׳.',
  'skills': ['Flutter', 'Dart', 'Firebase', ' '],
  'experience': ['עוזרת הוראה, מכללת כנרת'],
  'projects': ['אפליקציית הזמנות ב-Flutter', 'בוט טלגרם'],
};

void main() {
  group('F5-2: file checks before sending', () {
    test('a PDF up to 2MB passes', () {
      expect(() => CvReader.check('cv.PDF', pdf(1000)), returnsNormally);
      expect(
        () => CvReader.check('cv.pdf', pdf(CvReader.maxBytes)),
        returnsNormally,
      );
    });

    test('over 2MB is refused', () {
      expect(
        () => CvReader.check('cv.pdf', pdf(CvReader.maxBytes + 1)),
        throwsA(
          isA<CvException>().having(
            (e) => e.kind,
            'kind',
            CvErrorKind.tooLarge,
          ),
        ),
      );
    });

    test('not a PDF (by name or by content) is refused', () {
      for (final (name, bytes) in [
        ('cv.docx', pdf(100)),
        ('cv.pdf', Uint8List.fromList(utf8.encode('hello, not a pdf'))),
      ]) {
        expect(
          () => CvReader.check(name, bytes),
          throwsA(
            isA<CvException>().having(
              (e) => e.kind,
              'kind',
              CvErrorKind.notPdf,
            ),
          ),
        );
      }
    });
  });

  group('reading', () {
    test('sends the PDF and keeps a clean summary', () async {
      final client = FakeAiClient(Map.of(cvReply));
      final cv = await CvReader(client).read('cv.pdf', pdf(500));
      expect(client.requests.single['action'], 'read_cv');
      expect(
        base64Decode(client.requests.single['pdfBase64'] as String).length,
        500,
      );
      expect(cv.fileName, 'cv.pdf');
      expect(cv.skills, ['Flutter', 'Dart', 'Firebase']);
      expect(cv.projects, hasLength(2));
    });

    test('not a CV, or nothing read, says so', () async {
      for (final reply in <Map<String, dynamic>>[
        {'isCv': false},
        {...cvReply, 'skills': <String>[]},
      ]) {
        await expectLater(
          CvReader(FakeAiClient(reply)).read('cv.pdf', pdf(500)),
          throwsA(
            isA<CvException>().having((e) => e.kind, 'kind', CvErrorKind.notCv),
          ),
        );
      }
    });

    test('no server: a clear "try again" error', () async {
      await expectLater(
        CvReader(FakeAiClient(null)).read('cv.pdf', pdf(500)),
        throwsA(
          isA<CvException>().having(
            (e) => e.kind,
            'kind',
            CvErrorKind.unavailable,
          ),
        ),
      );
    });
  });

  group('store', () {
    test(
      'upload saves; a failed upload keeps the previous CV (AC-3)',
      () async {
        final repository = InMemoryCvRepository();
        final client = FakeAiClient(Map.of(cvReply));
        final store = CvStore(repository: repository, reader: CvReader(client));
        await store.upload('first.pdf', pdf(100));
        expect(repository.cv!.fileName, 'first.pdf');

        client.reply = {'isCv': false};
        await expectLater(
          store.upload('second.pdf', pdf(100)),
          throwsA(isA<CvException>()),
        );
        expect(store.cv!.fileName, 'first.pdf');
        expect(store.isBusy, isFalse);

        await store.delete();
        expect(store.hasCv, isFalse);
        expect(repository.cv, isNull);
      },
    );

    test('signed out (no reader): upload is not possible', () async {
      final store = CvStore();
      await expectLater(
        store.upload('cv.pdf', pdf(100)),
        throwsA(
          isA<CvException>().having(
            (e) => e.kind,
            'kind',
            CvErrorKind.unavailable,
          ),
        ),
      );
    });
  });

  test(
    'AC-2: the CV goes with the request, and CV questions are marked',
    () async {
      final cv = CvReader.parse(cvReply, 'cv.pdf');
      final client = FakeAiClient({
        'jobDetected': true,
        'jobTitle': 'מפתח/ת Flutter',
        'requirements': ['Flutter'],
        'questions': [
          {'text': 'ספרו על עצמכם בקצרה?', 'category': 'general'},
          {'text': 'באפליקציית ההזמנות, איך ניהלתם state?', 'category': 'cv'},
          {
            'text': 'מה ההבדל בין Stateless ל-Stateful?',
            'category': 'professional',
          },
        ],
      });
      final result = await AiQuestionGenerator(client).generate(
        InterviewSettings(
          jobAdText: TestData.flutterAdHe,
          questionCount: 3,
          cv: cv,
        ),
      );
      final sent = client.requests.single['cv'] as Map<String, dynamic>;
      expect(sent['projects'], cv.projects);
      expect(sent.containsKey('fileName'), isFalse);
      expect(result.interview!.questions[1].category, QuestionCategory.cv);

      // A general interview ignores the CV.
      await AiQuestionGenerator(client).generate(
        InterviewSettings(jobAdText: TestData.flutterAdHe, cv: cv),
        forceGeneral: true,
      );
      expect(client.requests.last.containsKey('cv'), isFalse);
    },
  );

  test('summary survives a save and load', () {
    final cv = CvReader.parse(cvReply, 'cv.pdf');
    final back = CvProfile.fromJson(cv.toJson());
    expect(back.skills, cv.skills);
    expect(back.experience, cv.experience);
    expect(back.fileName, 'cv.pdf');
  });
}
