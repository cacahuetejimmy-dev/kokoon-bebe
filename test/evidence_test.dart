import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/core/models/evidence.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/evidence/evidence_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('fichier découpé en morceaux puis relu', () async {
    final s = await createDemoSession();
    final bytes = Uint8List.fromList(
      List.generate(1600 * 1024, (i) => i % 251),
    );
    await s.blobs.put('b1', bytes, mime: 'audio/mp4');
    // Relu depuis la base, pas depuis le cache.
    final fresh = await createDemoSession();
    expect(await fresh.blobs.get('b1'), isNull); // autre base
    final parts = await s.firestore
        .collection('families')
        .doc('demo')
        .collection('blobs')
        .doc('b1')
        .collection('parts')
        .get();
    expect(parts.docs.length, 3);
    expect(await s.blobs.get('b1'), bytes);
  });

  testWidgets('preuves : un son apparaît dans le dossier', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(createDemoSession);
    await tester.runAsync(
      () => saveEvidence(
        session!,
        childId: 'lou',
        type: EvidenceType.audio,
        bytes: Uint8List.fromList([1, 2, 3]),
        ext: 'm4a',
        mime: 'audio/mp4',
        durationSeconds: 12,
      ),
    );
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dossier'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Preuves'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preuves'));
    await tester.pumpAndSettle();
    expect(find.text('Tout (1)'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.graphic_eq));
    await tester.pumpAndSettle();
    expect(find.text('0:12'), findsOneWidget);
    expect(find.textContaining('Pris par Maman'), findsOneWidget);
  });
}
