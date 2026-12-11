import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_interview/core/routes/app_routes.dart';
import 'package:pocket_interview/models/answer.dart';
import 'package:pocket_interview/models/interview.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/screens/feedback/feedback_screen.dart';
import 'package:pocket_interview/screens/interview/interview_screen.dart';
import 'package:pocket_interview/services/app_settings.dart';
import 'package:pocket_interview/services/interview_repository.dart';
import 'package:pocket_interview/services/local_answer_analyzer.dart';
import 'package:pocket_interview/services/local_question_generator.dart';
import 'package:pocket_interview/services/speech_transcriber.dart';
import 'package:pocket_interview/state/app_scope.dart';
import 'package:pocket_interview/state/history_store.dart';

import '../fake_transcriber.dart';
import '../test_data.dart';

late FakeTranscriber fake;
late InMemoryAppSettings settings;

Future<void> _open(
  WidgetTester tester,
  Interview interview, {
  bool consent = true,
  bool available = true,
}) async {
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  fake = FakeTranscriber(available: available);
  settings = InMemoryAppSettings(voiceConsent: consent);

  await tester.pumpWidget(
    AppScope(
      history: HistoryStore(InMemoryInterviewRepository()),
      child: MaterialApp(
        locale: const Locale('he'),
        supportedLocales: const [Locale('he')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routes: {
          '/': (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.interview,
                arguments: interview,
              ),
              child: const Text('start'),
            ),
          ),
          AppRoutes.interview: (context) => InterviewScreen(
            analyzer: LocalAnswerAnalyzer(delay: Duration.zero),
            transcriber: fake,
            settings: settings,
          ),
          AppRoutes.feedback: (context) => const FeedbackScreen(),
        },
      ),
    ),
  );
  await tester.tap(find.text('start'));
  await tester.pumpAndSettle();
}

Future<void> _tapStart(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('voiceStartButton')));
  await tester.pump();
}

/// Taps "סיום" and lets the final result and SnackBar arrive.
Future<void> _tapStop(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('voiceStopButton')));
  await tester.pump();
  await tester.pump();
}

String _field(WidgetTester tester) => tester
    .widget<TextField>(find.byKey(const Key('answerField')))
    .controller!
    .text;

bool _enabled(WidgetTester tester, String label) {
  final button = tester.widget<ButtonStyleButton>(
    find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    ),
  );
  return button.onPressed != null;
}

void main() {
  late Interview he;
  late Interview en;
  setUpAll(() async {
    final generator = LocalQuestionGenerator(delay: Duration.zero);
    he = (await generator.generate(
      const InterviewSettings(
        jobAdText: TestData.flutterAdHe,
        questionCount: 3,
      ),
    )).interview!;
    en = (await generator.generate(
      const InterviewSettings(
        jobAdText: TestData.serviceAdEn,
        questionCount: 3,
        language: InterviewLanguage.en,
      ),
    )).interview!;
  });

  testWidgets('AC-3: explains first; nothing starts until the user agrees', (
    tester,
  ) async {
    await _open(tester, he, consent: false);
    await _tapStart(tester);
    await tester.pumpAndSettle();
    expect(find.text('מענה בקול'), findsOneWidget);
    expect(find.textContaining('לא מקליטה ולא שומרת אודיו'), findsOneWidget);

    await tester.tap(find.text('ביטול'));
    await tester.pumpAndSettle();
    expect(fake.starts, 0);
    expect(settings.voiceConsent, isFalse);

    await _tapStart(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('הבנתי, להקליט'));
    await tester.pump();
    expect(fake.starts, 1);
    expect(settings.voiceConsent, isTrue);
    expect(find.text('0:00 / 3:00'), findsOneWidget);
    await _tapStop(tester);
  });

  testWidgets('AC-1: the transcript goes into the field, editable, and sends', (
    tester,
  ) async {
    await _open(tester, he);
    await _tapStart(tester);
    expect(fake.lastLocale, 'he-IL');
    expect(find.text('דברו עכשיו…'), findsOneWidget);

    // F4-8: nothing else while recording.
    expect(_enabled(tester, 'שלח לניתוח'), isFalse);
    expect(_enabled(tester, 'דלג על השאלה'), isFalse);

    await tester.pump(const Duration(seconds: 42));
    expect(find.text('0:42 / 3:00'), findsOneWidget);
    fake.say(TestData.goodAnswerHe);
    await tester.pump();
    expect(find.text(TestData.goodAnswerHe), findsOneWidget); // live text

    await _tapStop(tester);
    expect(_field(tester), TestData.goodAnswerHe);
    expect(find.text('בדקו ותקנו את התמליל לפני השליחה.'), findsOneWidget);

    // FR-6: edit before sending.
    await tester.enterText(
      find.byKey(const Key('answerField')),
      '${_field(tester)} תיקון קטן.',
    );
    await tester.pump();
    expect(_enabled(tester, 'שלח לניתוח'), isTrue);
    await tester.tap(find.text('שלח לניתוח'));
    await tester.pumpAndSettle();
    expect(find.text('משוב לשאלה 1'), findsOneWidget);
  });

  testWidgets('AC-2: at 3:00 the recording stops and keeps the text', (
    tester,
  ) async {
    await _open(tester, he);
    await _tapStart(tester);
    fake.say('אני מתחיל לענות', isFinal: true);
    await tester.pump(const Duration(minutes: 3));
    await tester.pump();
    await tester.pump();
    expect(_field(tester), 'אני מתחיל לענות');
    expect(find.textContaining('עברו 3 דקות'), findsOneWidget);
    expect(find.byKey(const Key('voiceStartButton')), findsOneWidget);
  });

  testWidgets('the transcript is added after text already typed', (
    tester,
  ) async {
    await _open(tester, he);
    await tester.enterText(find.byKey(const Key('answerField')), 'התחלתי.');
    await tester.pump();
    await _tapStart(tester);
    fake.say('והמשכתי בקול', isFinal: true);
    await _tapStop(tester);
    expect(_field(tester), 'התחלתי. והמשכתי בקול');
  });

  testWidgets(
    'AC-4: unsupported browser or blocked mic explains; typing works',
    (tester) async {
      await _open(tester, he, available: false);
      await _tapStart(tester);
      await tester.pump();
      expect(
        find.text('המענה בקול לא נתמך במכשיר הזה. אפשר לענות בהקלדה.'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextField>(find.byKey(const Key('answerField'))).enabled,
        isTrue,
      );

      fake.available = true;
      await _tapStart(tester);
      fake.fail(SpeechErrorKind.permissionDenied);
      await tester.pump();
      expect(find.textContaining('אין הרשאה למיקרופון'), findsOneWidget);
    },
  );

  testWidgets('English interview listens in English', (tester) async {
    await _open(tester, en);
    await _tapStart(tester);
    expect(fake.lastLocale, 'en-US');
    await _tapStop(tester);
    expect(find.textContaining('לא זוהה דיבור'), findsOneWidget);
  });

  test('F4-10: answers keep how they were given; old saves read as typed', () {
    final json = {
      'questionOrder': 1,
      'text': 't',
      'attemptNo': 1,
      'createdAt': '2026-12-11T10:00:00.000',
      'feedback': {
        'contentScore': 5,
        'structureScore': 5,
        'clarityScore': 5,
        'languageScore': 5,
        'strengths': ['a', 'b'],
        'improvements': ['c', 'd'],
        'improvedAnswer': 'x',
      },
    };
    expect(Answer.fromJson(json).inputMode, AnswerInputMode.typed);
    final voice = Answer.fromJson({...json, 'inputMode': 'voice'});
    expect(voice.inputMode, AnswerInputMode.voice);
    expect(voice.toJson()['inputMode'], 'voice');
  });
}
