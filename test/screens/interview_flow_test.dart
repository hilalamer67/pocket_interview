import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_interview/core/routes/app_routes.dart';
import 'package:pocket_interview/models/interview.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/screens/feedback/feedback_screen.dart';
import 'package:pocket_interview/screens/interview/interview_screen.dart';
import 'package:pocket_interview/screens/summary/summary_screen.dart';
import 'package:pocket_interview/services/local_answer_analyzer.dart';
import 'package:pocket_interview/services/interview_repository.dart';
import 'package:pocket_interview/services/local_question_generator.dart';
import 'package:pocket_interview/state/app_scope.dart';
import 'package:pocket_interview/state/history_store.dart';

import '../test_data.dart';

/// A 3-question Hebrew interview built from the Flutter ad.
Future<Interview> _interview() async =>
    (await LocalQuestionGenerator(delay: Duration.zero).generate(
      const InterviewSettings(
        jobAdText: TestData.flutterAdHe,
        questionCount: 3,
      ),
    )).interview!;

/// Opens S4 with [interview] from a start page, like S3 does.
Future<void> _openInterview(WidgetTester tester, Interview interview) async {
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    AppScope(
      history: HistoryStore(InMemoryInterviewRepository()),
      child: MaterialApp(
        locale: const Locale('he'),
        supportedLocales: const [Locale('he')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routes: {
          '/': (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.interview,
                  arguments: interview,
                ),
                child: const Text('start'),
              ),
            ),
          ),
          AppRoutes.interview: (context) => InterviewScreen(
            analyzer: LocalAnswerAnalyzer(delay: Duration.zero),
          ),
          AppRoutes.feedback: (context) => const FeedbackScreen(),
          AppRoutes.summary: (context) => const SummaryScreen(),
        },
      ),
    ),
  );
  await tester.tap(find.text('start'));
  await tester.pumpAndSettle();
}

Future<void> _answer(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('answerField')), text);
  await tester.pump();
  await tester.tap(find.text('שלח לניתוח'));
  await tester.pumpAndSettle();
}

ElevatedButton _sendButton(WidgetTester tester) => tester.widget(
  find.ancestor(
    of: find.text('שלח לניתוח'),
    matching: find.byWidgetPredicate((w) => w is ElevatedButton),
  ),
);

void main() {
  late Interview interview;
  setUpAll(() async => interview = await _interview());

  testWidgets('AC-2: under 5 words "שלח לניתוח" is disabled with a hint', (
    tester,
  ) async {
    await _openInterview(tester, interview);
    expect(_sendButton(tester).onPressed, isNull);
    expect(find.text('כתבו לפחות 5 מילים (חסרות 5)'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('answerField')),
      'אחת שתיים שלוש',
    );
    await tester.pump();
    expect(find.text('כתבו לפחות 5 מילים (חסרות 2)'), findsOneWidget);
    expect(find.text('3 מילים'), findsOneWidget);
    expect(_sendButton(tester).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('answerField')),
      'אחת שתיים שלוש ארבע חמש',
    );
    await tester.pump();
    expect(_sendButton(tester).onPressed, isNotNull);
  });

  testWidgets('AC-1: an answer opens S5 with 4 scores, 2 + 2 and a sample', (
    tester,
  ) async {
    await _openInterview(tester, interview);
    await _answer(tester, TestData.goodAnswerHe);

    expect(find.text('משוב לשאלה 1'), findsOneWidget);
    expect(find.text('ציון התשובה'), findsOneWidget);
    for (final label in ['תוכן', 'מבנה', 'בהירות', 'שפה ומילות מילוי']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('מה היה טוב'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(2));
    expect(find.text('מה לשפר'), findsOneWidget);
    expect(find.byIcon(Icons.lightbulb), findsNWidgets(2));
    expect(find.text('תשובה משופרת לדוגמה'), findsOneWidget);
    expect(find.text('המשוב נוצר אוטומטית ונועד לתרגול בלבד.'), findsOneWidget);
    expect(find.text('לשאלה הבאה'), findsOneWidget);
  });

  testWidgets('AC-4: "ענה שוב" keeps the question and shows the change', (
    tester,
  ) async {
    await _openInterview(tester, interview);
    await _answer(tester, TestData.fillerAnswerHe);
    expect(find.textContaining('ניסיון 1'), findsOneWidget);

    await tester.tap(find.text('ענה שוב'));
    await tester.pumpAndSettle();
    expect(find.text('שאלה 1 מתוך 3'), findsOneWidget);
    expect(find.text('0 מילים'), findsOneWidget, reason: 'field is cleared');

    await _answer(tester, TestData.goodAnswerHe);
    expect(find.textContaining('ניסיון 2'), findsOneWidget);
    expect(find.textContaining('שיפור של +'), findsOneWidget);
  });

  testWidgets('AC-3: skipping moves on and marks the question "דולגה"', (
    tester,
  ) async {
    await _openInterview(tester, interview);
    await tester.tap(find.text('דלג על השאלה'));
    await tester.pumpAndSettle();
    expect(find.text('שאלה 2 מתוך 3'), findsOneWidget);

    await tester.tap(find.text('כל השאלות (3)'));
    await tester.pumpAndSettle();
    expect(find.text('דולגה'), findsOneWidget);
    expect(find.text('שאלה נוכחית'), findsOneWidget);
  });

  testWidgets('F2-9: after the last question the summary opens', (
    tester,
  ) async {
    await _openInterview(tester, interview);
    await tester.tap(find.text('דלג על השאלה'));
    await tester.pumpAndSettle();
    await _answer(tester, TestData.goodAnswerHe); // question 2
    await tester.tap(find.text('לשאלה הבאה'));
    await tester.pumpAndSettle();
    expect(find.text('שאלה 3 מתוך 3'), findsOneWidget);

    await _answer(tester, TestData.goodAnswerHe);
    expect(find.text('לסיכום הראיון'), findsOneWidget);
    await tester.tap(find.text('לסיכום הראיון'));
    await tester.pumpAndSettle();
    expect(find.text('סיכום הראיון'), findsOneWidget);
  });

  testWidgets('F2-11: leaving mid-interview asks first', (tester) async {
    await _openInterview(tester, interview);
    await tester.enterText(
      find.byKey(const Key('answerField')),
      'התחלתי לכתוב',
    );
    await tester.pump();

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('לצאת מהראיון?'), findsOneWidget);

    await tester.tap(find.text('להישאר'));
    await tester.pumpAndSettle();
    expect(find.text('שאלה 1 מתוך 3'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('לצאת'));
    await tester.pumpAndSettle();
    expect(find.text('start'), findsOneWidget);
  });
}
