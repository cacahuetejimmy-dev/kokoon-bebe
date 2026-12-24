import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/koko/koko_avatar.dart';
import 'package:kokoon_bebe/features/koko/koko_buddy.dart';
import 'package:kokoon_bebe/features/reminders/reminder_plan.dart';
import 'package:kokoon_bebe/features/treatments/treatments_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  testWidgets('Koko suit sur les pages et propose une action', (tester) async {
    KokoBuddy.enabled = true;
    addTearDown(() => KokoBuddy.enabled = false);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();
    expect(find.text('Autre conseil'), findsNothing);

    await tester.tap(find.text('RDV').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Ce mois-ci pour'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Bilan du mois'));
    await tester.pumpAndSettle();
    expect(find.text('Garde'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Questions').last);
    await tester.pumpAndSettle();
    expect(find.text('Autre conseil'), findsOneWidget);
    // On peut pousser Koko s'il gêne.
    final koko = find.byType(KokoAvatar);
    final before = tester.getCenter(koko);
    await tester.drag(koko, const Offset(-120, -60));
    await tester.pumpAndSettle();
    expect(tester.getCenter(koko).dx, lessThan(before.dx - 80));
    // Poussé tout à gauche : la bulle s'ouvre vers la droite, lisible.
    await tester.drag(koko, const Offset(-400, 0));
    await tester.pumpAndSettle();
    final kokoLeft = tester.getTopLeft(koko).dx;
    final bubble = tester.getRect(find.text('Autre conseil'));
    expect(kokoLeft, lessThan(60));
    expect(bubble.left, greaterThan(kokoLeft - 10));
    expect(bubble.right, lessThan(390));
    // Appui long : Koko se range ; la languette le fait revenir.
    await tester.longPress(koko);
    await tester.pumpAndSettle();
    expect(find.text('Autre conseil'), findsNothing);
    await tester.tap(find.byType(KokoAvatar));
    await tester.pumpAndSettle();
    expect(find.text('Autre conseil'), findsOneWidget);
    await tester.tap(find.text('Plus tard'));
    await tester.pumpAndSettle();
    expect(find.text('Autre conseil'), findsNothing);
    // Laisse expirer le minuteur de la bulle.
    await tester.pump(const Duration(seconds: 11));
  });
  testWidgets('un rappel arrivé est montré par Koko à l\'ouverture', (
    tester,
  ) async {
    KokoBuddy.enabled = true;
    addTearDown(() => KokoBuddy.enabled = false);
    addTearDown(() => reminderNotice.value = null);
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();
    reminderNotice.value = const ReminderNotice(
      kind: ReminderKind.dose,
      title: 'Amoxicilline · Lou',
      body: 'Matin : 5 ml.',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Rappel de traitement'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Voir la prise'));
    await tester.pumpAndSettle();
    expect(find.byType(TreatmentsScreen), findsOneWidget);
    expect(reminderNotice.value, isNull);
    await tester.pump(const Duration(seconds: 11));
  });
}
