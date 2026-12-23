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
  setUp(FamilyWords.clear);

  test('garde : chaque personne une seule fois (Papa, pas Jimy)', () {
    final jimy = _m('j', 'Jimy', ParentRole.papa);
    final people = carePeople([jimy], jimy);
    expect(people, ['Maman', 'Papa', 'Mamie', 'Nounou']);
  });

  test('garde : les parents s’appellent Papa et Maman, plus familial', () {
    final elo = _m('e', 'Élodie', ParentRole.maman);
    final jimy = _m('j', 'Jimy', ParentRole.papa);
    expect(carePeople([elo, jimy], elo), ['Maman', 'Papa', 'Mamie', 'Nounou']);
    // Un ancien planning qui disait « Jimy » s'affiche « Papa ».
    expect(FamilyWords.who('Jimy'), 'Papa');
    expect(FamilyWords.who('Mamie'), 'Mamie');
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
