import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/core/models/childcare.dart';
import 'package:kokoon_bebe/core/models/entity.dart';
import 'package:kokoon_bebe/core/models/family_event.dart';
import 'package:kokoon_bebe/core/models/treatment.dart';
import 'package:kokoon_bebe/features/family_data/family_data.dart';

void main() {
  final t0 = DateTime(2027, 1, 4); // lundi
  EntityMeta m(String id) => EntityMeta.create(id: id, by: 'maman', at: t0);
  final amox = Treatment(
    m('amox'),
    childId: 'lou',
    medication: 'Amoxicilline',
    dose: '2,5 ml',
    plans: const [
      DosePlan(slot: DoseSlot.matin, minutes: 480),
      DosePlan(slot: DoseSlot.midi, minutes: 750),
      DosePlan(slot: DoseSlot.soir, minutes: 1140, giver: Giver.mamie),
    ],
    startDate: t0,
    endDate: t0.add(const Duration(days: 6)),
  );
  final plan = CarePlan(
    m('lou'),
    days: {
      ...CarePlan.defaultDays,
      3: const CareDay(keeper: Giver.nounou),
    },
  );
  final closed = FamilyEvent(
    m('ferm'),
    title: 'Crèche fermée',
    category: 'fermeture',
    start: DateTime(2027, 1, 7),
    end: DateTime(2027, 1, 7),
    keeper: Giver.mamie,
  );
  FamilyData data({List<DoseGiven> doses = const []}) => FamilyData(
    children: const [],
    treatments: [amox],
    doses: doses,
    carePlans: [plan],
    events: [closed],
    now: t0,
  );
  Giver midiOn(DateTime d) => data()
      .dosesOn('lou', d)
      .firstWhere((x) => x.plan.slot == DoseSlot.midi)
      .giver;

  test('« selon la garde » suit la semaine type et les événements', () {
    expect(midiOn(DateTime(2027, 1, 4)), Giver.creche); // lundi
    expect(midiOn(DateTime(2027, 1, 6)), Giver.nounou); // mercredi
    expect(midiOn(DateTime(2027, 1, 7)), Giver.mamie); // crèche fermée
    expect(midiOn(DateTime(2027, 1, 9)), Giver.parents); // samedi
    final monday = data().dosesOn('lou', t0);
    expect(monday.first.giver, Giver.parents); // matin à la maison
    expect(monday.last.giver, Giver.mamie); // choix explicite gardé
  });

  test('durée et prise déjà donnée', () {
    expect(data().dosesOn('lou', DateTime(2027, 1, 10)).length, 3);
    expect(data().dosesOn('lou', DateTime(2027, 1, 11)), isEmpty);
    final given = DoseGiven(
      m(DoseGiven.idFor('amox', t0, DoseSlot.matin)),
      childId: 'lou',
      treatmentId: 'amox',
      slot: DoseSlot.matin,
      givenAt: t0,
      givenByName: 'Papa',
    );
    final ds = data(doses: [given]).dosesOn('lou', t0);
    expect(ds.first.done, isTrue);
    expect(ds[1].done, isFalse);
  });
}
