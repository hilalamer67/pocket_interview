import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pocket_interview/app.dart';

import 'test_data.dart';

void main() {
  testWidgets('walks the interview flow S1 → S2 → S3 → S4 → S5 → S6 → S2', (
    tester,
  ) async {
    await tester.pumpWidget(const PocketInterviewApp());

    // S1 welcome
    expect(find.text('ראיון בכיס'), findsOneWidget);
    await tester.tap(find.text('בואו נתחיל'));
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
    await tester.tap(find.text('שלח לניתוח'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('לסיכום הראיון'));
    await tester.pumpAndSettle();
    expect(find.text('סיכום הראיון'), findsOneWidget);

    // Back home
    await tester.tap(find.text('לבית'));
    await tester.pumpAndSettle();
    expect(find.text('אין עדיין ראיונות'), findsOneWidget);
  });

  testWidgets('bottom navigation switches between home, history and profile', (
    tester,
  ) async {
    await tester.pumpWidget(const PocketInterviewApp());
    await tester.tap(find.text('בואו נתחיל'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('היסטוריית ראיונות'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text('פרופיל והגדרות'), findsOneWidget);
  });

  testWidgets('app is laid out right-to-left', (tester) async {
    await tester.pumpWidget(const PocketInterviewApp());
    final context = tester.element(find.text('בואו נתחיל'));
    expect(Directionality.of(context), TextDirection.rtl);
  });
}
