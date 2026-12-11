import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_interview/app.dart';
import 'package:pocket_interview/services/auth_service.dart';
import 'package:pocket_interview/services/cv_service.dart';
import 'package:pocket_interview/services/interview_repository.dart';
import 'package:pocket_interview/widgets/cv_card.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../fake_auth.dart';
import '../services/ai_engines_test.dart' show FakeAiClient;
import '../services/cv_service_test.dart' show cvReply, pdf;

late FakeAiClient ai;
late InMemoryCvRepository cvRepository;

Future<void> _openProfile(WidgetTester tester) async {
  tester.view.physicalSize = const Size(420, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  ai = FakeAiClient(Map.of(cvReply));
  cvRepository = InMemoryCvRepository();
  await tester.pumpWidget(
    PocketInterviewApp(
      auth: FakeAuthService(
        signedIn: const AppUser(id: 'u1', email: 'sama@example.com'),
      ),
      repositoryFor: (_) => InMemoryInterviewRepository(),
      cvRepositoryFor: (_) => cvRepository,
      cvReader: CvReader(ai),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.person_outline));
  await tester.pumpAndSettle();
}

Future<void> _upload(WidgetTester tester, {bool firstTime = false}) async {
  await tester.tap(find.byKey(const Key('cvUploadButton')));
  await tester.pumpAndSettle();
  if (firstTime) {
    expect(find.text('העלאת קורות חיים'), findsWidgets);
    expect(find.textContaining('קובץ ה-PDF עצמו לא נשמר'), findsOneWidget);
    await tester.tap(find.text('הבנתי, להעלות'));
    await tester.pumpAndSettle();
  }
}

void main() {
  tearDown(() => CvCard.pickOverride = null);

  testWidgets('AC-1: upload shows the skills and projects that were read', (
    tester,
  ) async {
    await _openProfile(tester);
    CvCard.pickOverride = () async => (name: 'sama-cv.pdf', bytes: pdf(800));
    await _upload(tester, firstTime: true);

    expect(find.text('קורות החיים נקראו ונשמרו'), findsOneWidget);
    expect(find.text('sama-cv.pdf'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('תפקיד אחד · 2 פרויקטים'), findsOneWidget);
    expect(cvRepository.cv!.fileName, 'sama-cv.pdf');

    // The explanation is shown only once (F5-5).
    await _upload(tester);
    expect(find.text('הבנתי, להעלות'), findsNothing);
  });

  testWidgets('AC-3: a large file or a non-PDF is refused', (tester) async {
    await _openProfile(tester);
    CvCard.pickOverride = () async =>
        (name: 'big.pdf', bytes: pdf(CvReader.maxBytes + 10));
    await _upload(tester, firstTime: true);
    expect(find.text('הקובץ גדול מ-2MB. נסו קובץ קטן יותר.'), findsOneWidget);
    expect(ai.requests, isEmpty);

    CvCard.pickOverride = () async => (name: 'cv.docx', bytes: pdf(10));
    await _upload(tester);
    expect(find.text('אפשר להעלות רק קובץ PDF.'), findsOneWidget);
    expect(cvRepository.cv, isNull);
  });

  testWidgets('cancelling the file picker does nothing', (tester) async {
    await _openProfile(tester);
    CvCard.pickOverride = () async => null;
    await _upload(tester, firstTime: true);
    expect(ai.requests, isEmpty);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('AC-4 and F5-8: delete the CV, and "delete all" includes it', (
    tester,
  ) async {
    await _openProfile(tester);
    CvCard.pickOverride = () async => (name: 'cv.pdf', bytes: pdf(800));
    await _upload(tester, firstTime: true);

    await tester.tap(find.byKey(const Key('cvDeleteButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('מחק'));
    await tester.pumpAndSettle();
    expect(cvRepository.cv, isNull);
    expect(find.text('קורות החיים נמחקו'), findsOneWidget);

    // Upload again; no interviews, yet "delete all" is enabled for the CV.
    await _upload(tester);
    await tester.tap(find.text('מחק את כל הנתונים'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('מחק הכל'));
    await tester.pumpAndSettle();
    expect(cvRepository.cv, isNull);
  });

  testWidgets('F5-6: S3 offers the CV switch once there is a CV', (
    tester,
  ) async {
    await _openProfile(tester);
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ראיון חדש'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('useCvSwitch')), findsNothing);
    expect(find.textContaining('העלו קורות חיים בפרופיל'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    CvCard.pickOverride = () async => (name: 'cv.pdf', bytes: pdf(800));
    await _upload(tester, firstTime: true);
    await tester.pump(const Duration(seconds: 5)); // the SnackBar goes away
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ראיון חדש'));
    await tester.pumpAndSettle();
    final toggle = tester.widget<SwitchListTile>(
      find.byKey(const Key('useCvSwitch')),
    );
    expect(toggle.value, isTrue);
    expect(find.text('cv.pdf'), findsOneWidget);
  });
}
