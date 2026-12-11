import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_interview/core/routes/app_routes.dart';
import 'package:pocket_interview/models/interview.dart';
import 'package:pocket_interview/models/interview_result.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/screens/feedback/feedback_screen.dart';
import 'package:pocket_interview/screens/interview/interview_screen.dart';
import 'package:pocket_interview/screens/shell/home_shell.dart';
import 'package:pocket_interview/screens/summary/summary_screen.dart';
import 'package:pocket_interview/services/interview_repository.dart';
import 'package:pocket_interview/services/local_answer_analyzer.dart';
import 'package:pocket_interview/services/local_question_generator.dart';
import 'package:pocket_interview/state/app_scope.dart';
import 'package:pocket_interview/state/history_store.dart';
import 'package:pocket_interview/widgets/interview_tile.dart';
import 'package:pocket_interview/widgets/score_chart.dart';

import '../result_factory.dart';
import '../test_data.dart';

/// The app from the home shell, with [saved] interviews already stored.
Future<HistoryStore> _pumpApp(
  WidgetTester tester, {
  List<InterviewResult> saved = const [],
}) async {
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final store = HistoryStore(InMemoryInterviewRepository(saved));
  await store.load();
  await tester.pumpWidget(
    AppScope(
      history: store,
      child: MaterialApp(
        locale: const Locale('he'),
        supportedLocales: const [Locale('he')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        initialRoute: AppRoutes.home,
        routes: {
          AppRoutes.home: (context) => const HomeShell(),
          AppRoutes.interview: (context) => InterviewScreen(
            analyzer: LocalAnswerAnalyzer(delay: Duration.zero),
          ),
          AppRoutes.feedback: (context) => const FeedbackScreen(),
          AppRoutes.summary: (context) => const SummaryScreen(),
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

Future<void> _startInterview(WidgetTester tester, Interview interview) async {
  Navigator.of(tester.element(find.byType(HomeShell)))
      .pushNamed(AppRoutes.interview, arguments: interview);
  await tester.pumpAndSettle();
}

/// Answers the current question and taps the main button on S5.
Future<void> _answerAndContinue(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('answerField')), text);
  await tester.pump();
  await tester.tap(find.text('שלח לניתוח'));
  await tester.pumpAndSettle();
  final next = find.text('לשאלה הבאה');
  await tester.tap(
    next.evaluate().isNotEmpty ? next : find.text('לסיכום הראיון'),
  );
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, IconData icon) async {
  await tester.tap(find.byIcon(icon).last);
  await tester.pumpAndSettle();
}

void main() {
  late Interview interview;
  setUpAll(() async {
    interview = (await LocalQuestionGenerator(delay: Duration.zero).generate(
      const InterviewSettings(
        jobAdText: TestData.flutterAdHe,
        questionCount: 3,
      ),
    )).interview!;
  });

  testWidgets('AC-1 + AC-2: summary, saved to history, weak practice', (
    tester,
  ) async {
    final store = await _pumpApp(tester);
    await _startInterview(tester, interview);

    await _answerAndContinue(tester, TestData.goodAnswerHe);
    await _answerAndContinue(tester, TestData.fillerAnswerHe); // weak
    await tester.tap(find.text('דלג על השאלה'));
    await tester.pumpAndSettle();

    // AC-1: S6 with an overall score, 3 strengths and 3 improvements.
    expect(find.text('סיכום הראיון'), findsOneWidget);
    expect(find.text('ציון כללי'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(3));
    expect(find.byIcon(Icons.lightbulb), findsNWidgets(3));
    expect(find.text('נענו 2 מתוך 3 · דולגו 1'), findsOneWidget);
    expect(find.text('דולגה'), findsOneWidget);

    // Saved (F3-4), with both answers and the skip.
    expect(store.items, hasLength(1));
    expect(store.latest!.answeredCount, 2);
    expect(store.latest!.skipped, {3});

    // AC-2: practice only the weak question.
    await tester.tap(find.text('תרגלו שוב את החלשות (1)'));
    await tester.pumpAndSettle();
    expect(find.text('שאלה 1 מתוך 1'), findsOneWidget);
    expect(find.text(interview.questions[1].text), findsOneWidget);
  });

  testWidgets('AC-1: "לבית" shows the interview on home and in history', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _startInterview(tester, interview);
    for (var i = 0; i < 3; i++) {
      await _answerAndContinue(tester, TestData.goodAnswerHe);
    }
    expect(find.textContaining('תרגלו שוב'), findsNothing, reason: 'no weak');

    await tester.tap(find.text('לבית'));
    await tester.pumpAndSettle();
    expect(find.byType(InterviewTile), findsOneWidget); // F3-8
    expect(find.text('אין עדיין ראיונות'), findsNothing);

    await _openTab(tester, Icons.history);
    expect(find.text('ראיון אחד'), findsOneWidget);
    expect(find.text('הגרף יופיע אחרי 2 ראיונות.'), findsOneWidget);
  });

  testWidgets('all questions skipped: no score and nothing saved', (
    tester,
  ) async {
    final store = await _pumpApp(tester);
    await _startInterview(tester, interview);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('דלג על השאלה'));
      await tester.pumpAndSettle();
    }
    expect(find.text('לא נענו שאלות בראיון הזה'), findsOneWidget);
    expect(store.items, isEmpty);
  });

  testWidgets('AC-3: 4 interviews newest first, chart with 4 points', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      saved: [
        for (final (day, title) in [
          (3, 'משרה ג'),
          (1, 'משרה א'),
          (4, 'משרה ד'),
          (2, 'משרה ב'),
        ])
          resultWithScores(
            [day + 4],
            id: title,
            jobTitle: title,
            completedAt: DateTime(2026, 12, day),
          ),
      ],
    );
    await _openTab(tester, Icons.history);

    expect(find.byType(InterviewTile), findsNWidgets(4));
    final y = [
      for (final t in ['משרה ד', 'משרה ג', 'משרה ב', 'משרה א'])
        tester.getTopLeft(find.text(t)).dy,
    ];
    expect(y, orderedEquals([...y]..sort()), reason: 'newest on top');
    expect(find.text('04.12.2026 · שאלה אחת'), findsOneWidget);

    final chart = tester.widget<ScoreChart>(find.byType(ScoreChart));
    expect(chart.points.map((p) => p.score), [5, 6, 7, 8], reason: 'oldest');

    // Tapping a row opens its summary.
    await tester.tap(find.text('משרה ב'));
    await tester.pumpAndSettle();
    expect(find.text('סיכום הראיון'), findsOneWidget);
    expect(find.text('משרה ב'), findsOneWidget);
  });

  testWidgets('AC-4: deleting one interview asks first', (tester) async {
    final store = await _pumpApp(
      tester,
      saved: [
        resultWithScores([7], id: 'a', jobTitle: 'משרה א'),
        resultWithScores([8], id: 'b', jobTitle: 'משרה ב'),
      ],
    );
    await _openTab(tester, Icons.history);
    final deleteA = find.descendant(
      of: find.ancestor(
        of: find.text('משרה א'),
        matching: find.byType(InterviewTile),
      ),
      matching: find.byIcon(Icons.delete_outline),
    );

    await tester.tap(deleteA);
    await tester.pumpAndSettle();
    expect(find.text('למחוק את הראיון?'), findsOneWidget);
    await tester.tap(find.text('ביטול'));
    await tester.pumpAndSettle();
    expect(store.items, hasLength(2));

    await tester.tap(deleteA);
    await tester.pumpAndSettle();
    await tester.tap(find.text('מחק'));
    await tester.pumpAndSettle();
    expect(store.items.map((r) => r.id), ['b']);
    expect(find.text('משרה א'), findsNothing);
    expect(find.text('הראיון נמחק'), findsOneWidget);
  });

  testWidgets('AC-5: "מחק את כל הנתונים" empties history and home', (
    tester,
  ) async {
    final store = await _pumpApp(
      tester,
      saved: [
        resultWithScores([7], id: 'a'),
        resultWithScores([5], id: 'b'),
      ],
    );
    expect(find.byType(InterviewTile), findsOneWidget); // latest on home

    await _openTab(tester, Icons.person_outline);
    expect(find.text('6.0'), findsOneWidget, reason: 'average of 7 and 5');
    await tester.tap(find.text('מחק את כל הנתונים'));
    await tester.pumpAndSettle();
    expect(find.text('למחוק את כל הנתונים?'), findsOneWidget);
    await tester.tap(find.text('מחק הכל'));
    await tester.pumpAndSettle();
    expect(store.items, isEmpty);

    await _openTab(tester, Icons.history);
    expect(find.text('אין עדיין ראיונות'), findsOneWidget);
    await _openTab(tester, Icons.home_outlined);
    expect(find.text('אין עדיין ראיונות'), findsOneWidget);
  });
}
