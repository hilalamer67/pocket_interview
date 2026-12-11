import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_interview/app.dart';
import 'package:pocket_interview/screens/welcome/welcome_screen.dart';
import 'package:pocket_interview/services/auth_service.dart';
import 'package:pocket_interview/services/interview_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../fake_auth.dart';
import '../result_factory.dart';

late FakeAuthService auth;

/// Each user has their own interviews (AC-4).
final Map<String, InMemoryInterviewRepository> accounts = {};

Future<void> _open(WidgetTester tester, {AppUser? signedIn}) async {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  auth = FakeAuthService(signedIn: signedIn);
  accounts.clear();
  await tester.pumpWidget(
    PocketInterviewApp(
      auth: auth,
      repositoryFor: (user) =>
          accounts.putIfAbsent(user.id, InMemoryInterviewRepository.new),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pump();
}

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('authSubmit')));
  await tester.pumpAndSettle();
}

Future<void> _signIn(WidgetTester tester, String email, String password) async {
  await _fill(tester, 'emailField', email);
  await _fill(tester, 'passwordField', password);
  await _submit(tester);
}

void main() {
  testWidgets('AC-1: sign-up sends a confirmation email', (tester) async {
    await _open(tester);
    await tester.tap(find.text('הרשמה').first);
    await tester.pumpAndSettle();

    await _fill(tester, 'emailField', 'sama@example.com');
    await _fill(tester, 'passwordField', 'secret123');
    await _fill(tester, 'confirmPasswordField', 'secret123');
    await _submit(tester);

    expect(auth.accounts['sama@example.com'], 'secret123');
    expect(find.text('שלחנו לך מייל אימות'), findsOneWidget);
    expect(find.byKey(const Key('confirmPasswordField')), findsNothing);

    // Not confirmed yet.
    await _signIn(tester, 'sama@example.com', 'secret123');
    expect(find.textContaining('צריך לאשר את האימייל'), findsOneWidget);
  });

  testWidgets('F6-2: the fields are checked before sending', (tester) async {
    await _open(tester);
    await tester.tap(find.text('הרשמה').first);
    await tester.pumpAndSettle();

    await _fill(tester, 'emailField', 'not-an-email');
    await _fill(tester, 'passwordField', 'short');
    await _fill(tester, 'confirmPasswordField', 'other');
    await _submit(tester);
    expect(find.text('הזינו כתובת אימייל תקינה.'), findsOneWidget);
    expect(
      find.text('הסיסמה צריכה להיות באורך 8 תווים לפחות.'),
      findsOneWidget,
    );
    expect(find.text('הסיסמאות לא זהות.'), findsOneWidget);
    expect(auth.accounts, isEmpty);
  });

  testWidgets('F6-3: an email already registered says so', (tester) async {
    await _open(tester);
    auth.accounts['sama@example.com'] = 'secret123';
    await tester.tap(find.text('הרשמה').first);
    await tester.pumpAndSettle();
    await _fill(tester, 'emailField', 'sama@example.com');
    await _fill(tester, 'passwordField', 'another123');
    await _fill(tester, 'confirmPasswordField', 'another123');
    await _submit(tester);
    expect(find.text('האימייל הזה כבר רשום. נסו להתחבר.'), findsOneWidget);
  });

  testWidgets('AC-2: sign in, see your interviews; sign out back to S1', (
    tester,
  ) async {
    await _open(tester);
    auth.accounts['sama@example.com'] = 'secret123';
    accounts['id-sama@example.com'] = InMemoryInterviewRepository([
      resultWithScores([8], id: 'a'),
    ]);

    await _signIn(tester, 'sama@example.com', 'wrong-pass');
    expect(find.text('האימייל או הסיסמה שגויים.'), findsOneWidget);

    auth.failNext = AuthFailureKind.network;
    await _signIn(tester, 'sama@example.com', 'secret123');
    expect(find.textContaining('אין חיבור לאינטרנט'), findsOneWidget);

    await _signIn(tester, 'sama@example.com', 'secret123');
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.text('ראיון חדש'), findsOneWidget);

    // S8: the email, and sign-out.
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text('sama@example.com'), findsOneWidget);
    expect(find.text('1'), findsOneWidget); // one saved interview
    await tester.tap(find.byKey(const Key('signOutButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'התנתקות'));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(auth.currentUser, isNull);
  });

  testWidgets('F6-5: signed in earlier, the app opens on home', (tester) async {
    await _open(
      tester,
      signedIn: const AppUser(id: 'u1', email: 'sama@example.com'),
    );
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.text('ראיון חדש'), findsOneWidget);
  });

  testWidgets('AC-4: each user sees only their own interviews', (tester) async {
    await _open(tester);
    auth.accounts['sama@example.com'] = 'secret123';
    auth.accounts['moh@example.com'] = 'secret456';
    accounts['id-sama@example.com'] = InMemoryInterviewRepository([
      resultWithScores([8], id: 'a'),
      resultWithScores([6], id: 'b'),
    ]);

    await _signIn(tester, 'moh@example.com', 'secret456');
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('AC-3: forgot password → link → choose a new password', (
    tester,
  ) async {
    await _open(tester);
    auth.accounts['moh@example.com'] = 'old-pass1';
    await _fill(tester, 'emailField', 'moh@example.com');
    await tester.tap(find.text('שכחתי סיסמה'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('resetEmailField')))
          .controller!
          .text,
      'moh@example.com',
    );
    await tester.tap(find.text('שלחו קישור'));
    await tester.pumpAndSettle();
    expect(auth.resetEmailsSent, ['moh@example.com']);
    expect(find.textContaining('שלחנו אליו קישור'), findsOneWidget);

    // The emailed link opens the app.
    auth.openResetLink('moh@example.com');
    await tester.pumpAndSettle();
    expect(find.text('בחירת סיסמה חדשה'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('newPasswordField')), 'short');
    await tester.tap(find.text('שמירה'));
    await tester.pump();
    expect(
      find.text('הסיסמה צריכה להיות באורך 8 תווים לפחות.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('newPasswordField')),
      'new-pass123',
    );
    await tester.tap(find.text('שמירה'));
    await tester.pumpAndSettle();
    expect(auth.lastNewPassword, 'new-pass123');
    expect(find.text('הסיסמה החדשה נשמרה'), findsOneWidget);
    expect(find.text('ראיון חדש'), findsOneWidget); // signed in, home
  });

  test('Supabase error codes map to Hebrew messages', () {
    AuthFailureKind kind(String code, [String status = '400']) =>
        SupabaseAuthService.kindOf(
          sb.AuthApiException('x', code: code, statusCode: status),
        );
    expect(kind('invalid_credentials'), AuthFailureKind.invalidCredentials);
    expect(kind('email_not_confirmed'), AuthFailureKind.emailNotConfirmed);
    expect(kind('user_already_exists'), AuthFailureKind.alreadyRegistered);
    expect(kind('over_email_send_rate_limit'), AuthFailureKind.rateLimited);
    expect(kind('otp_expired'), AuthFailureKind.linkExpired);
    expect(kind('anything', '429'), AuthFailureKind.rateLimited);
    expect(kind('anything'), AuthFailureKind.other);
    expect(
      SupabaseAuthService.kindOf(sb.AuthRetryableFetchException()),
      AuthFailureKind.network,
    );
  });
}
