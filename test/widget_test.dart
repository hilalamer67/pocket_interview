import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pocket_interview/app.dart';
import 'package:pocket_interview/services/auth_service.dart';
import 'package:pocket_interview/services/interview_repository.dart';
import 'package:pocket_interview/widgets/interview_tile.dart';

import 'fake_auth.dart';
import 'test_data.dart';

/// The app with a user already signed in (feature 6), so it opens on home.
Widget signedInApp() => PocketInterviewApp(
  auth: FakeAuthService(
    signedIn: const AppUser(id: 'u1', email: 'sama@example.com'),
  ),
  repositoryFor: (_) => InMemoryInterviewRepository(),
);

/// Types a good answer on S4 and sends it; ends on S5.
Future<void> answer(WidgetTester tester) async {
  final field = find.byKey(const Key('answerField'));
  await tester.ensureVisible(field);
  await tester.enterText(field, TestData.goodAnswerHe);
  await tester.pump();
  await tester.tap(find.text('שלח לניתוח'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('walks the interview flow S2 → S3 → S4 → S5 → S6 → S2', (
    tester,
  ) async {
    // A tall phone screen, so S4's answer field is built without scrolling.
    tester.view.physicalSize = const Size(420, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(signedInApp());
    await tester.pumpAndSettle();

    // S2 home
    expect(find.text('אין עדיין ראיונות'), findsOneWidget);
    await tester.tap(find.text('ראיון חדש'));
    await tester.pumpAndSettle();

    // S3 → S4 → S5 → S6 (the generator's short delay is fake time here)
    await tester.enterText(
      find.byKey(const Key('jobAdField')),
      TestData.flutterAdHe,
    );
    await tester.pump();
    await tester.tap(find.text('צור ראיון'));
    await tester.pumpAndSettle();

    // Question 1: answer → S5 → next. Questions 2–5: skip. Question 6: answer.
    await answer(tester);
    await tester.tap(find.text('לשאלה הבאה'));
    await tester.pumpAndSettle();
    for (var i = 2; i <= 5; i++) {
      expect(find.text('שאלה $i מתוך 6'), findsOneWidget);
      await tester.ensureVisible(find.text('דלג על השאלה'));
      await tester.tap(find.text('דלג על השאלה'));
      await tester.pumpAndSettle();
    }
    await answer(tester);
    await tester.tap(find.text('לסיכום הראיון'));
    await tester.pumpAndSettle();
    expect(find.text('סיכום הראיון'), findsOneWidget);

    // Back home
    await tester.tap(find.text('לבית'));
    await tester.pumpAndSettle();
    // F3-8: the finished interview is saved and shown as the latest one.
    expect(find.byType(InterviewTile), findsOneWidget);
    expect(find.text('אין עדיין ראיונות'), findsNothing);
  });

  testWidgets('bottom navigation switches between home, history and profile', (
    tester,
  ) async {
    await tester.pumpWidget(signedInApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(
      find.text('כל ראיון שתסיימו יישמר כאן, עם הציון והמשוב.'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('מחק את כל הנתונים'), 200);
    expect(find.text('מחק את כל הנתונים'), findsOneWidget);
  });

  testWidgets('app is laid out right-to-left', (tester) async {
    await tester.pumpWidget(
      PocketInterviewApp(
        auth: FakeAuthService(),
        repositoryFor: (_) => InMemoryInterviewRepository(),
      ),
    );
    final context = tester.element(find.text('שכחתי סיסמה'));
    expect(Directionality.of(context), TextDirection.rtl);
  });
}
