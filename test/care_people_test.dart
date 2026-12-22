import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/core/models/childcare.dart';
import 'package:kokoon_bebe/core/models/family.dart';
import 'package:kokoon_bebe/core/models/treatment.dart';
import 'package:kokoon_bebe/features/agenda/care_tab.dart';

Member _m(String uid, String name, ParentRole role) => Member(
  uid: uid,
  displayName: name,
  role: role,
  colorValue: 0,
  joinedAt: DateTime(2026),
);

void main() {
  test('garde : chaque personne une seule fois (Jimy remplace Papa)', () {
    final jimy = _m('j', 'Jimy', ParentRole.papa);
    final people = carePeople([jimy], jimy);
    expect(people, ['Maman', 'Jimy', 'Mamie', 'Nounou']);
  });

  test('garde : les deux parents par leur prénom', () {
    final elo = _m('e', 'Élodie', ParentRole.maman);
    final jimy = _m('j', 'Jimy', ParentRole.papa);
    expect(carePeople([elo, jimy], elo), ['Élodie', 'Jimy', 'Mamie', 'Nounou']);
  });

  test('encart garde masqué après l’heure de récupération', () {
    const d = CareDay(
      keeper: Giver.creche,
      pickBy: 'Papa',
      pickMinutes: 17 * 60 + 30,
    );
    expect(careCardVisible(d, DateTime(2026, 12, 22, 17, 29)), isTrue);
    expect(careCardVisible(d, DateTime(2026, 12, 22, 17, 30)), isFalse);
    expect(
      careCardVisible(const CareDay(), DateTime(2026, 12, 22, 22)),
      isTrue,
    );
  });
}
