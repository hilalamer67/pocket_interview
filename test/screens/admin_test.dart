import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_interview/app.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/screens/admin/admin_screen.dart';
import 'package:pocket_interview/services/admin_service.dart';
import 'package:pocket_interview/services/auth_service.dart';
import 'package:pocket_interview/services/interview_repository.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../fake_auth.dart';

Future<void> _start(WidgetTester tester, AdminRepository admin) async {
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  await tester.pumpWidget(
    PocketInterviewApp(
      auth: FakeAuthService(
        signedIn: const AppUser(id: 'u1', email: 'admin@example.com'),
      ),
      repositoryFor: (_) => InMemoryInterviewRepository(),
      admin: admin,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openProfile(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.person_outline));
  await tester.pumpAndSettle();
}

Future<void> _openAdmin(WidgetTester tester) async {
  await _openProfile(tester);
  await tester.tap(find.byKey(const Key('managerEntry')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('AC-1: a regular user sees no manager entry or screen', (
    tester,
  ) async {
    await _start(tester, InMemoryAdminRepository());
    await _openProfile(tester);
    expect(find.byKey(const Key('managerEntry')), findsNothing);

    await tester.pumpWidget(
      MaterialApp(home: AdminScreen(repository: InMemoryAdminRepository())),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('מיועד למנהלי התוכן בלבד'), findsOneWidget);
  });

  testWidgets('AC-2: a manager sees the usage totals, counts only', (
    tester,
  ) async {
    await _start(
      tester,
      InMemoryAdminRepository(
        manager: true,
        fixedStats: const ManagerStats(
          users: 14,
          activeUsers7d: 5,
          interviews: 37,
          interviews7d: 9,
          cvProfiles: 6,
          activeQuestions: 3,
        ),
      ),
    );
    await _openAdmin(tester);
    expect(find.text('ממשק ניהול'), findsOneWidget);
    expect(find.text('משתמשים רשומים'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('37'), findsOneWidget);
    expect(find.textContaining('לא רואה ראיונות'), findsOneWidget);
  });

  testWidgets('AC-3: add, switch off and delete a question', (tester) async {
    final admin = InMemoryAdminRepository(manager: true);
    await _start(tester, admin);
    await _openAdmin(tester);
    await tester.tap(find.text('מאגר שאלות'));
    await tester.pumpAndSettle();
    expect(find.textContaining('אין עדיין שאלות'), findsOneWidget);

    await tester.tap(find.byKey(const Key('addQuestion')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('questionText')), 'קצר');
    await tester.tap(find.byKey(const Key('saveQuestion')));
    await tester.pumpAndSettle();
    expect(find.textContaining('קצרה מדי'), findsOneWidget);

    const text = 'ספרו על פעם שקיבלתם החלטה בלי כל המידע.';
    await tester.enterText(find.byKey(const Key('questionText')), text);
    await tester.tap(find.byKey(const Key('saveQuestion')));
    await tester.pumpAndSettle();
    expect(find.text(text), findsOneWidget);
    expect(admin.questions.single.language, InterviewLanguage.he);
    expect(admin.questions.single.active, isTrue);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(admin.questions.single.active, isFalse);
    expect(find.text('כבויה'), findsOneWidget);

    await tester.tap(find.byTooltip('מחיקה'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('מחק'));
    await tester.pumpAndSettle();
    expect(admin.questions, isEmpty);
    expect(find.text('השאלה נמחקה'), findsOneWidget);
  });

  testWidgets('AC-4: the notice the manager saves appears on home', (
    tester,
  ) async {
    final admin = InMemoryAdminRepository(manager: true);
    await _start(tester, admin);
    expect(find.byKey(const Key('appNotice')), findsNothing);

    await _openAdmin(tester);
    await tester.enterText(
      find.byKey(const Key('noticeField')),
      'ביום חמישי תתבצע תחזוקה בין 22:00 ל-23:00.',
    );
    await tester.tap(find.byKey(const Key('noticeActive')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveNotice')));
    await tester.pumpAndSettle();
    expect(admin.currentNotice.isVisible, isTrue);
    expect(find.text('ההודעה נשמרה ומוצגת לכל המשתמשים'), findsOneWidget);

    // A new home screen (e.g. the next launch) shows it.
    await tester.pumpWidget(const SizedBox());
    await _start(tester, admin);
    expect(find.byKey(const Key('appNotice')), findsOneWidget);
    expect(find.textContaining('תתבצע תחזוקה'), findsOneWidget);
  });

  testWidgets('AC-5: an empty notice cannot be switched on', (tester) async {
    await _start(tester, InMemoryAdminRepository(manager: true));
    await _openAdmin(tester);
    await tester.tap(find.byKey(const Key('noticeActive')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveNotice')));
    await tester.pumpAndSettle();
    expect(find.text('כדי להציג הודעה, צריך לכתוב אותה.'), findsOneWidget);
  });
}
