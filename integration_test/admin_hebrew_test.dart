// Runs on a real device or emulator: types Hebrew into the manager's
// screens with the device's own text input.
//
//   flutter test integration_test/admin_hebrew_test.dart -d <device>
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_interview/app.dart';
import 'package:pocket_interview/models/interview_settings.dart';
import 'package:pocket_interview/services/admin_service.dart';
import 'package:pocket_interview/services/auth_service.dart';
import 'package:pocket_interview/services/interview_repository.dart';

import '../test/fake_auth.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a manager writes a question and a notice in Hebrew', (
    tester,
  ) async {
    final admin = InMemoryAdminRepository(manager: true);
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
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('managerEntry')));
    await tester.pumpAndSettle();

    // The notice, in Hebrew.
    const notice = 'ביום חמישי בין 22:00 ל-23:00 תתבצע תחזוקה.';
    await tester.enterText(find.byKey(const Key('noticeField')), notice);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('saveNotice')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('noticeActive')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveNotice')));
    await tester.pumpAndSettle();
    expect(admin.currentNotice.message, notice);
    expect(admin.currentNotice.isVisible, isTrue);

    // A question, in Hebrew.
    await tester.tap(find.text('מאגר שאלות'));
    await tester.pumpAndSettle();
    // Let the "saved" message go away before using the bottom button.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addQuestion')));
    await tester.pumpAndSettle();
    const question = 'ספרו על פעם שקיבלתם החלטה חשובה בלי כל המידע.';
    await tester.enterText(find.byKey(const Key('questionText')), question);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveQuestion')));
    await tester.pumpAndSettle();

    expect(find.text(question), findsOneWidget);
    expect(admin.questions.single.text, question);
    expect(admin.questions.single.language, InterviewLanguage.he);
  });
}
