import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_interview/core/routes/app_routes.dart';
import 'package:pocket_interview/screens/interview/interview_screen.dart';
import 'package:pocket_interview/screens/setup/interview_setup_screen.dart';
import 'package:pocket_interview/services/local_question_generator.dart';

import '../test_data.dart';

/// S3 with the real routes to S4, in Hebrew RTL like the app.
Widget _app() => MaterialApp(
  locale: const Locale('he'),
  supportedLocales: const [Locale('he')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  routes: {
    '/': (context) => InterviewSetupScreen(
      generator: LocalQuestionGenerator(delay: Duration.zero),
    ),
    AppRoutes.interview: (context) => const InterviewScreen(),
  },
);

/// A tall screen, so the whole form and S4 fit without scrolling.
void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Types the ad and lets the button rebuild before the next tap.
Future<void> _enterAd(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('jobAdField')), text);
  await tester.pump();
}

ElevatedButton _createButton(WidgetTester tester) => tester.widget(
  find.ancestor(
    of: find.text('צור ראיון'),
    matching: find.byWidgetPredicate((w) => w is ElevatedButton),
  ),
);

void main() {
  testWidgets('AC-2: button disabled and hint shown under 50 characters', (
    tester,
  ) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_app());

    expect(_createButton(tester).onPressed, isNull);
    expect(find.text('יש להדביק לפחות 50 תווים (חסרים 50)'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('jobAdField')), 'a' * 30);
    await tester.pump();
    expect(_createButton(tester).onPressed, isNull);
    expect(find.text('יש להדביק לפחות 50 תווים (חסרים 20)'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('jobAdField')), 'a' * 50);
    await tester.pump();
    expect(_createButton(tester).onPressed, isNotNull);
    expect(find.textContaining('יש להדביק לפחות'), findsNothing);
  });

  testWidgets('AC-1: creates an interview and opens S4 with the questions', (
    tester,
  ) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_app());
    await _enterAd(tester, TestData.flutterAdHe);
    await tester.tap(find.text('מקצועי'));
    await tester.pump();
    await tester.tap(find.text('צור ראיון'));
    await tester.pumpAndSettle();

    // S4: title, requirements and "1 of 6" (default count).
    expect(
      find.text('מפתח/ת Flutter לחברת סטארטאפ בתחום הבריאות'),
      findsOneWidget,
    );
    expect(find.text('דרישות שזוהו במודעה'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('שאלה 1 מתוך 6'), findsOneWidget);
    expect(find.text('כל השאלות (6)'), findsOneWidget);
  });

  testWidgets('question count slider changes the number of questions', (
    tester,
  ) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_app());
    await _enterAd(tester, TestData.flutterAdHe);
    // Drag the slider to its minimum end (RTL: the minimum is on the right).
    await tester.drag(find.byType(Slider), const Offset(600, 0));
    await tester.pump();
    expect(find.text('מספר שאלות: 3'), findsOneWidget);

    await tester.tap(find.text('צור ראיון'));
    await tester.pumpAndSettle();
    expect(find.text('שאלה 1 מתוך 3'), findsOneWidget);
  });

  testWidgets('AC-3: non-job text offers to fix it or start a general one', (
    tester,
  ) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_app());
    await _enterAd(tester, TestData.recipe);
    await tester.tap(find.text('צור ראיון'));
    await tester.pumpAndSettle();

    expect(find.text('לא זיהינו מודעת דרושים'), findsOneWidget);

    // "Fix the text" closes the dialog and keeps the text.
    await tester.tap(find.text('לתקן את הטקסט'));
    await tester.pumpAndSettle();
    expect(find.text('לא זיהינו מודעת דרושים'), findsNothing);
    expect(find.text(TestData.recipe), findsOneWidget);

    // "General interview" builds one and opens S4.
    await tester.tap(find.text('צור ראיון'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ראיון כללי'));
    await tester.pumpAndSettle();
    expect(find.text('ראיון כללי'), findsOneWidget); // app bar title
    expect(find.text('שאלה 1 מתוך 6'), findsOneWidget);
    expect(find.text('דרישות שזוהו במודעה'), findsNothing);
  });

  testWidgets('shows "בונה את הראיון…" and locks the button while building', (
    tester,
  ) async {
    _useTallScreen(tester);
    await tester.pumpWidget(
      MaterialApp(
        routes: {
          '/': (context) => InterviewSetupScreen(
            generator: LocalQuestionGenerator(
              delay: const Duration(seconds: 1),
            ),
          ),
          AppRoutes.interview: (context) => const InterviewScreen(),
        },
      ),
    );
    await _enterAd(tester, TestData.flutterAdHe);
    await tester.tap(find.text('צור ראיון'));
    await tester.pump();

    expect(find.text('בונה את הראיון…'), findsOneWidget);
    expect(find.text('צור ראיון'), findsNothing, reason: 'no second tap');

    await tester.pumpAndSettle();
    expect(find.text('שאלה 1 מתוך 6'), findsOneWidget);
  });

  testWidgets('S4 without an interview shows "לא נמצא ראיון"', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: InterviewScreen()));
    expect(find.text('לא נמצא ראיון'), findsOneWidget);
  });
}
