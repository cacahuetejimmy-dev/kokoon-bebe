import 'dart:math';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/core/data/family_service.dart';
import 'package:kokoon_bebe/core/data/pending_write.dart';
import 'package:kokoon_bebe/core/models/family.dart';

void main() {
  late FakeFirebaseFirestore db;
  var now = DateTime(2026, 12, 21, 9);
  FamilyService svc(String uid) => FamilyService(
    firestore: db,
    uid: uid,
    errors: WriteErrorReporter(),
    clock: () => now,
    random: Random(1),
  );

  setUp(() {
    db = FakeFirebaseFirestore();
    now = DateTime(2026, 12, 21, 9);
  });

  test('créer une famille rattache le parent', () async {
    final maman = svc('maman');
    final w = maman.createFamily(
      name: 'Famille de Lou',
      displayName: 'Elodie',
      role: ParentRole.maman,
    );
    await w.serverAck;
    expect(await maman.currentFamilyId(), w.value);
    final members = await maman.watchMembers(w.value).first;
    expect(members.single.isParent, isTrue);
    expect(members.single.label, 'Elodie');
  });

  test('le second parent rejoint avec un code à usage unique', () async {
    final fid = svc('maman')
        .createFamily(name: 'F', displayName: 'Elodie', role: ParentRole.maman)
        .value;
    final invite = svc('maman').createInvite(familyId: fid).value;
    expect(invite.code, hasLength(6));
    expect(invite.code, isNot(contains('O')));

    final papa = await svc('papa').join(
      code: invite.code.toLowerCase(),
      displayName: 'Thomas',
      role: ParentRole.papa,
    );
    expect(papa.isParent, isTrue);
    expect(await svc('papa').currentFamilyId(), fid);

    expect(
      () => svc('autre').join(code: invite.code, displayName: 'X'),
      throwsA(
        isA<JoinException>().having(
          (e) => e.reason,
          'reason',
          JoinError.alreadyUsed,
        ),
      ),
    );
  });

  test('un code expiré ou inconnu est refusé', () async {
    final fid = svc('maman')
        .createFamily(name: 'F', displayName: 'Elodie', role: ParentRole.maman)
        .value;
    final invite = svc('maman').createInvite(familyId: fid).value;
    now = now.add(const Duration(days: 8));
    await expectLater(
      svc('papa').join(code: invite.code, displayName: 'T'),
      throwsA(
        isA<JoinException>().having(
          (e) => e.reason,
          'reason',
          JoinError.expired,
        ),
      ),
    );
    await expectLater(
      svc('papa').join(code: 'ZZZZZZ', displayName: 'T'),
      throwsA(
        isA<JoinException>().having(
          (e) => e.reason,
          'reason',
          JoinError.unknownCode,
        ),
      ),
    );
  });

  test(
    'la nounou reçoit un accès limité, puis un RDV confié qui se referme',
    () async {
      final maman = svc('maman');
      final fid = maman
          .createFamily(
            name: 'F',
            displayName: 'Elodie',
            role: ParentRole.maman,
          )
          .value;
      final invite = maman
          .createInvite(
            familyId: fid,
            kind: MemberKind.guest,
            label: 'Nounou Sophie',
            scope: const GuestScope(childIds: ['lou']),
          )
          .value;
      final sophie = await svc('sophie')
          .join(code: invite.code, displayName: '');
      expect(sophie.isParent, isFalse);
      expect(sophie.label, 'Nounou Sophie');
      expect(memberCanSeeChild(sophie, 'lou'), isTrue);
      expect(memberCanSeeChild(sophie, 'emma'), isFalse);

      final rdv = DateTime(2027, 1, 8, 10, 30);
      await maman
          .grantAppointment(
            familyId: fid,
            guest: sophie,
            appointmentId: 'rdv1',
            until: defaultAppointmentAccessEnd(rdv),
          )
          .serverAck;
      var members = await maman.watchMembers(fid).first;
      var guest = members.firstWhere((m) => m.uid == 'sophie');
      expect(guest.scope!.canOpenAppointment('rdv1', rdv), isTrue);
      expect(
        guest.scope!.canOpenAppointment('rdv1', DateTime(2027, 1, 10)),
        isFalse,
      );

      await maman.closeAppointmentForGuests(
        familyId: fid,
        appointmentId: 'rdv1',
      );
      members = await maman.watchMembers(fid).first;
      guest = members.firstWhere((m) => m.uid == 'sophie');
      expect(guest.scope!.appointmentAccess, isEmpty);
      expect(guest.scope!.childIds, ['lou']);
    },
  );
}
