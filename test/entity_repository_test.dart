import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/core/data/entity_repository.dart';
import 'package:kokoon_bebe/core/data/pending_write.dart';
import 'package:kokoon_bebe/core/models/child.dart';

void main() {
  late FakeFirebaseFirestore db;
  var now = DateTime(2026, 12, 21, 9);
  EntityRepository<Child> repo(String uid) => EntityRepository<Child>(
    firestore: db,
    familyId: 'f1',
    collection: 'children',
    decode: Child.fromMap,
    currentUid: uid,
    errors: WriteErrorReporter(),
    summarize: (c) => c.firstName,
    clock: () => now,
  );

  setUp(() {
    db = FakeFirebaseFirestore();
    now = DateTime(2026, 12, 21, 9);
  });

  Future<List<Map<String, dynamic>>> history() async =>
      (await db.collection('families/f1/history').orderBy('at').get()).docs
          .map((d) => d.data())
          .toList();

  test('création visible tout de suite, avec auteur et historique', () async {
    final r = repo('maman');
    final w = r.create(
      Child(r.newMeta(), firstName: 'Lou', birthDate: DateTime(2026, 8, 9)),
    );
    final items = await r.watchItems().first;
    expect(items.single.firstName, 'Lou');
    expect(items.single.meta.createdBy, 'maman');
    await w.serverAck;
    final h = await history();
    expect(h.single['action'], 'create');
    expect(h.single['summary'], 'Lou');
  });

  test(
    'une modification garde l’ancienne valeur et ignore les champs inchangés',
    () async {
      final r = repo('maman');
      final lou = r
          .create(
            Child(
              r.newMeta(),
              firstName: 'Lou',
              birthDate: DateTime(2026, 8, 9),
            ),
          )
          .value;
      now = now.add(const Duration(hours: 1));
      final w = repo('papa').update(lou, {
        'firstName': 'Lou',
        'allergies': ['arachide'],
      });
      expect(w.value.allergies, ['arachide']);
      expect(w.value.meta.updatedBy, 'papa');
      await w.serverAck;
      final h = await history();
      expect(h.last['action'], 'update');
      final changes = (h.last['changes'] as Map).keys;
      expect(changes, ['allergies']);

      final same = repo('papa').update(w.value, {'firstName': 'Lou'});
      await same.serverAck;
      expect(await history(), hasLength(2));
    },
  );

  test('corbeille : masquée, restaurable, purgée après 30 jours', () async {
    final r = repo('maman');
    final lou = r
        .create(
          Child(r.newMeta(), firstName: 'Lou', birthDate: DateTime(2026, 8, 9)),
        )
        .value;
    await r.softDelete(lou).serverAck;
    expect(await r.watchItems().first, isEmpty);
    expect((await r.watch(onlyDeleted: true).first).items, hasLength(1));

    await r.restore(lou).serverAck;
    expect(await r.watchItems().first, hasLength(1));

    await r.softDelete(lou).serverAck;
    now = now.add(const Duration(days: 10));
    expect(await r.purgeExpired(), 0);
    now = now.add(const Duration(days: 25));
    expect(await r.purgeExpired(), 1);
    expect((await db.collection('families/f1/children').get()).docs, isEmpty);
  });
}
