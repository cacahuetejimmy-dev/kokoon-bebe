import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Horloge de test : aujourd'hui à 10 h, qui avance au rythme réel.
/// Rend les tests indépendants de l'heure à laquelle ils tournent
/// (ex. l'encart « Garde aujourd'hui » disparaît après la récupération).
DateTime Function() morningClock() {
  final base = DateTime.now();
  final start = DateTime(base.year, base.month, base.day, 10);
  return () => start.add(DateTime.now().difference(base));
}

/// Amène [f] au milieu de l'écran (hors de la zone du gros bouton Consulter).
Future<void> centerOn(WidgetTester tester, Finder f) async {
  await tester.runAsync(() async {});
  Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
  await tester.pumpAndSettle();
}

/// Fait défiler l'accueil jusqu'à [f], dans un sens puis dans l'autre :
/// l'ordre des cartes dépend du moment de la journée.
Future<void> showOnHome(WidgetTester tester, Finder f) async {
  final list = find
      .byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      )
      .first;
  await tester.fling(list, const Offset(0, 3000), 9000);
  await tester.pumpAndSettle();
  for (var i = 0; i < 40 && f.evaluate().isEmpty; i++) {
    await tester.drag(list, const Offset(0, -150));
    await tester.pumpAndSettle();
  }
  await centerOn(tester, f.first);
}
