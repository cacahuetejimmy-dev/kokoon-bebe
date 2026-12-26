import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/session.dart';
import '../core/ai/demo_ai.dart';
import '../core/data/draft_service.dart';
import '../core/data/pending_write.dart';
import '../core/models/child.dart';
import '../core/models/entity.dart';
import '../core/models/family.dart';
import '../core/models/childcare.dart';
import '../core/models/family_event.dart';
import '../core/models/pediatric.dart';
import '../core/models/journal.dart';
import '../core/models/measurement.dart';
import '../core/models/transmission.dart';
import '../core/models/treatment.dart';
import '../features/weather/weather.dart';
import 'demo_weather.dart';

/// Le stockage du navigateur peut être refusé (page intégrée) : la démo
/// garde alors ses brouillons en mémoire.
Future<SharedPreferences> _prefs() async {
  try {
    return await SharedPreferences.getInstance();
  } catch (_) {
    // Démo web sans stockage disponible : on garde les brouillons en mémoire.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }
}

/// Session de démonstration : même code que la vraie app, mais avec une base
/// en mémoire remplie d'exemples (Lou, 4 mois, et sa grande sœur Emma).
/// Sert pour la démo web tant que le projet Firebase n'existe pas.
/// Avec [rdvToday], le premier RDV tombe aujourd'hui à 10h30.
/// Avec [asGuest], la session est celle de la nounou (Sarah).
Future<AppSession> createDemoSession({
  bool asGuest = false,
  DateTime Function()? clock,
  bool rdvToday = false,
  Sky sky = Sky.pluie,
}) async {
  final db = FakeFirebaseFirestore();
  final now = (clock ?? DateTime.now)();
  const familyId = 'demo';
  final me = Member(
    uid: 'maman',
    displayName: 'Maman',
    role: ParentRole.maman,
    colorValue: 0xFF87A96B,
    joinedAt: now,
  );
  final session = AppSession(
    firestore: db,
    familyId: familyId,
    me: me,
    drafts: DraftService(await _prefs()),
    errors: WriteErrorReporter(),
    ai: DemoAi(),
    clock: clock,
  );
  session.weather.useSample(demoWeather(sky, now));

  EntityMeta meta(String id, {String by = 'maman', DateTime? at}) =>
      EntityMeta.create(id: id, by: by, at: at ?? now);
  DateTime day(int inDays, int h, [int m = 0]) =>
      DateTime(now.year, now.month, now.day + inDays, h, m);

  final lou = Child(
    meta('lou'),
    firstName: 'Lou',
    birthDate: DateTime(now.year, now.month - 4, now.day - 12),
    sex: Sex.garcon,
  );
  final emma = Child(
    meta('emma'),
    firstName: 'Emma',
    birthDate: DateTime(now.year - 3, now.month - 2, now.day),
    sex: Sex.fille,
  );
  final pros = [
    Practitioner(
      meta('martin'),
      name: 'Dr Claire Martin',
      kind: PractitionerKind.pediatre,
      phone: '02 40 00 00 00',
      address: '12 rue des Lilas, Nantes',
    ),
    Practitioner(
      meta('roux'),
      name: 'Dr Paul Roux',
      kind: PractitionerKind.orl,
      address: 'Clinique Jules Verne, Nantes',
    ),
    Practitioner(
      meta('petit'),
      name: 'Léa Petit',
      kind: PractitionerKind.kine,
      address: '4 place du Commerce, Nantes',
    ),
  ];
  final appts = [
    Appointment(
      meta('rdv1'),
      childId: 'lou',
      scheduledAt: day(rdvToday ? 0 : 18, 10, 30),
      prepDone: rdvToday ? const ['carnet'] : const [],
      practitionerId: 'martin',
      reason: AppointmentReason.visiteObligatoire,
      reasonDetail: 'Visite du 4e mois + vaccins',
      withVaccine: true,
    ),
    Appointment(
      meta('rdv2'),
      childId: 'lou',
      scheduledAt: day(44, 14),
      practitionerId: 'roux',
      reasonDetail: 'Contrôle des oreilles',
    ),
    Appointment(
      meta('rdv3'),
      childId: 'lou',
      scheduledAt: day(53, 9, 15),
      practitionerId: 'petit',
      reasonDetail: 'Séance de kiné (2 sur 6)',
    ),
    Appointment(
      meta('rdv4'),
      childId: 'lou',
      scheduledAt: day(77, 10),
      practitionerId: 'martin',
      reasonDetail: 'Visite du 5e mois + vaccins',
      withVaccine: true,
    ),
    Appointment(
      meta('rdv5'),
      childId: 'lou',
      scheduledAt: day(136, 16, 30),
      practitionerId: 'martin',
      reasonDetail: 'Visite du 6e mois',
    ),
    Appointment(
      meta('rdv0'),
      childId: 'lou',
      scheduledAt: day(-45, 11),
      practitionerId: 'martin',
      reasonDetail: 'Visite du 2e mois',
      status: AppointmentStatus.done,
    ),
    Appointment(
      meta('rdvx'),
      childId: 'lou',
      scheduledAt: day(-6, 17, 30),
      practitionerId: 'martin',
      reason: AppointmentReason.symptome,
      reasonDetail: 'Rhume et toux',
      status: AppointmentStatus.done,
    ),
    Appointment(
      meta('e1'),
      childId: 'emma',
      scheduledAt: day(22, 9),
      practitionerId: 'martin',
      reasonDetail: 'Certificat pour la piscine',
    ),
  ];
  final questions = [
    PediatricQuestion(
      meta('q1', at: day(-2, 21, 40)),
      childId: 'lou',
      text: 'Les petites rougeurs sur sa joue droite, faut-il une crème ?',
      category: QuestionCategory.peau,
      important: true,
    ),
    PediatricQuestion(
      meta('q2', by: 'papa', at: day(-4, 2, 15)),
      childId: 'lou',
      text: 'Il respire bruyamment la nuit, est-ce normal ?',
      category: QuestionCategory.respiration,
      important: true,
    ),
    PediatricQuestion(
      meta('q3', by: 'papa', at: day(-6, 14, 30)),
      childId: 'lou',
      text: 'Régurgitations après le biberon de 14h : changer de lait ?',
      category: QuestionCategory.digestion,
    ),
    PediatricQuestion(
      meta('q4', at: day(-3, 8, 5)),
      childId: 'lou',
      text:
          'Ses oreilles coulent encore un peu, faut-il un nouveau traitement ?',
      category: QuestionCategory.autre,
      appointmentId: 'rdv2',
    ),
    PediatricQuestion(
      meta('q5', at: day(-45, 11)),
      childId: 'lou',
      text: 'Peut-on espacer la vitamine D pendant les vacances ?',
      category: QuestionCategory.traitement,
      status: QuestionStatus.postponed,
    ),
  ];

  questions.addAll([
    PediatricQuestion(
      meta('q6', at: day(-7, 20)),
      childId: 'lou',
      text: 'Combien de fois par jour faire le lavage de nez ?',
      category: QuestionCategory.respiration,
      status: QuestionStatus.asked,
      appointmentId: 'rdvx',
      answer: 'Avant chaque biberon tant que le nez coule, puis matin et soir.',
    ),
    PediatricQuestion(
      meta('q7', by: 'papa', at: day(-7, 21)),
      childId: 'lou',
      text: 'Faut-il surélever le matelas pour la nuit ?',
      category: QuestionCategory.sommeil,
      status: QuestionStatus.asked,
      appointmentId: 'rdvx',
    ),
  ]);
  final reports = [
    ConsultationReport(
      meta('rdv0', at: day(-45, 11)),
      childId: 'lou',
      consent: RecordingConsent.accepted,
      startedAt: day(-45, 11, 5),
      endedAt: day(-45, 11, 24),
      recordedSeconds: 19 * 60,
      weightKg: 5.62,
      heightCm: 59.5,
      headCm: 39.5,
      conclusion: 'Bonne croissance. Vaccins du 2e mois faits.',
      validated: true,
    ),
    ConsultationReport(
      meta('rdvx', at: day(-6, 17, 30)),
      childId: 'lou',
      consent: RecordingConsent.accepted,
      startedAt: day(-6, 17, 35),
      endedAt: day(-6, 17, 47),
      recordedSeconds: 12 * 60,
      weightKg: 6.18,
      conclusion: 'Rhume sans gravité, pas d’antibiotique.',
    ),
  ];

  final today = DateTime(now.year, now.month, now.day);
  final treatments = [
    Treatment(
      meta('amox', at: day(-1, 18)),
      childId: 'lou',
      medication: 'Amoxicilline',
      dose: '2,5 ml',
      plans: const [
        DosePlan(slot: DoseSlot.matin, minutes: 8 * 60, giver: Giver.parents),
        DosePlan(slot: DoseSlot.midi, minutes: 12 * 60 + 30),
        DosePlan(slot: DoseSlot.soir, minutes: 19 * 60, giver: Giver.parents),
      ],
      startDate: today.subtract(const Duration(days: 1)),
      endDate: today.add(const Duration(days: 5)),
      notes: 'Bien agiter le flacon',
    ),
    Treatment(
      meta('vitd', at: day(-90, 9)),
      childId: 'lou',
      medication: 'Vitamine D',
      dose: '4 gouttes',
      plans: const [
        DosePlan(slot: DoseSlot.matin, minutes: 8 * 60, giver: Giver.parents),
      ],
      startDate: today.subtract(const Duration(days: 90)),
    ),
  ];
  final givenMorning = DoseGiven(
    meta(
      DoseGiven.idFor('vitd', today, DoseSlot.matin),
      by: 'papa',
      at: day(0, 8, 5),
    ),
    childId: 'lou',
    treatmentId: 'vitd',
    slot: DoseSlot.matin,
    givenAt: day(0, 8, 5),
    givenByName: 'Papa',
  );
  // Plus tard dans la journée, les prises passées sont déjà cochées.
  final givenLater = [
    for (final (slot, h, m, by, who) in [
      (DoseSlot.matin, 8, 5, 'papa', 'Papa'),
      (DoseSlot.midi, 12, 35, 'sarah', 'Nounou Sarah'),
      (DoseSlot.soir, 19, 5, 'maman', 'Maman'),
    ])
      if (now.hour >= 13 && now.isAfter(day(0, h, m)))
        DoseGiven(
          meta(DoseGiven.idFor('amox', today, slot), by: by, at: day(0, h, m)),
          childId: 'lou',
          treatmentId: 'amox',
          slot: slot,
          givenAt: day(0, h, m),
          givenByName: who,
        ),
  ];
  final carePlan = CarePlan(
    meta('lou'),
    days: {
      for (var d = 1; d <= 7; d++)
        d: d >= 6
            ? const CareDay()
            : CareDay(
                keeper: d == 3 || d == 4 ? Giver.nounou : Giver.creche,
                dropBy: d.isEven ? 'Papa' : 'Maman',
                dropMinutes: 8 * 60 + 30,
                pickBy: d == 3 ? 'Mamie' : 'Maman',
                pickMinutes: 17 * 60 + 30,
              ),
    },
  );
  final events = [
    FamilyEvent(
      meta('ferm'),
      title: 'Crèche fermée',
      category: 'fermeture',
      start: day(9, 0),
      end: day(10, 0),
      childIds: const ['lou'],
      keeper: Giver.mamie,
    ),
    FamilyEvent(
      meta('vac'),
      title: 'Vacances chez Mamie',
      category: 'vacances',
      start: day(30, 0),
      end: day(37, 0),
      keeper: Giver.parents,
    ),
    FamilyEvent(
      meta('anniv'),
      title: 'Anniversaire d’Emma',
      category: 'anniversaire',
      start: day(14, 15),
      end: day(14, 18),
      childIds: const ['emma'],
      allDay: false,
    ),
  ];

  final f = db.collection('families').doc(familyId);
  await f.set(
    Family(
      id: familyId,
      name: 'Famille de Lou',
      createdBy: 'maman',
      createdAt: now,
    ).toMap(),
  );
  await f.collection('members').doc('maman').set(me.toMap());
  for (final c in [lou, emma]) {
    await f.collection('children').doc(c.id).set(c.toMap());
  }
  for (final p in pros) {
    await f.collection('practitioners').doc(p.id).set(p.toMap());
  }
  for (final a in appts) {
    await f.collection('appointments').doc(a.id).set(a.toMap());
  }
  for (final q in questions) {
    await f.collection('questions').doc(q.id).set(q.toMap());
  }
  for (final r in reports) {
    await f.collection('consultations').doc(r.id).set(r.toMap());
  }
  for (final t in treatments) {
    await f.collection('treatments').doc(t.id).set(t.toMap());
  }
  for (final g in [givenMorning, ...givenLater]) {
    await f.collection('doses').doc(g.id).set(g.toMap());
  }
  await f.collection('childcare').doc(carePlan.id).set(carePlan.toMap());
  for (final e in events) {
    await f.collection('events').doc(e.id).set(e.toMap());
  }
  final sarah = Member(
    uid: 'sarah',
    displayName: 'Nounou Sarah',
    role: ParentRole.autre,
    colorValue: 0xFFC9A27E,
    joinedAt: now,
    kind: MemberKind.guest,
    scope: GuestScope(
      childIds: const ['lou'],
      role: 'nounou',
      appointmentAccess: {'rdv1': day(40, 0)},
    ),
  );
  await f.collection('members').doc(sarah.uid).set(sarah.toMap());
  final notes = [
    Transmission(
      meta('t1', by: 'sarah', at: day(0, 12, 40)),
      childId: 'lou',
      kind: TransmissionKind.repas,
      text: 'A tout fini. Biberon de 180 ml',
      byName: 'Nounou Sarah',
    ),
    Transmission(
      meta('t2', by: 'sarah', at: day(0, 15, 10)),
      childId: 'lou',
      kind: TransmissionKind.sieste,
      text: 'Sieste de 13h à 15h, bien dormi',
      byName: 'Nounou Sarah',
    ),
  ];
  for (final t in notes) {
    await f.collection('transmissions').doc(t.id).set(t.toMap());
  }
  final birth = lou.birthDate;
  final measures = [
    Measurement(
      meta('m0', at: birth),
      childId: 'lou',
      takenAt: birth,
      weightKg: 3.35,
      heightCm: 50,
      headCm: 35,
      note: 'Naissance',
    ),
    Measurement(
      meta('m1', at: birth.add(const Duration(days: 30))),
      childId: 'lou',
      takenAt: birth.add(const Duration(days: 30)),
      weightKg: 4.4,
      heightCm: 54.5,
    ),
    Measurement(
      meta('m2', at: day(-20, 10)),
      childId: 'lou',
      takenAt: day(-20, 10),
      weightKg: 5.95,
      heightCm: 63.5,
      headCm: 41,
    ),
  ];
  for (final m in measures) {
    await f.collection('measures').doc(m.id).set(m.toMap());
  }
  final journal = <JournalEntry>[
    BottleFeed(
      meta('j1', at: day(0, 7)),
      childId: 'lou',
      startedAt: day(0, 7),
      drunkMl: 150,
    ),
    SleepSession(
      meta('j2', at: day(0, 9)),
      childId: 'lou',
      startedAt: day(0, 9),
      endedAt: day(0, 10, 30),
    ),
    DiaperChange(
      meta('j3', at: day(0, 10, 35)),
      childId: 'lou',
      startedAt: day(0, 10, 35),
      pee: true,
      stool: true,
      stoolAspect: StoolAspect.normal,
    ),
    for (final (i, m) in const [(0, 860), (1, 1130), (2, 1240)])
      BottleFeed(
        meta('jb$i', at: day(0, 0, m)),
        childId: 'lou',
        startedAt: day(0, 0, m),
        drunkMl: const [150, 120, 180][i],
      ),
    for (final (i, m) in const [(0, 425), (1, 870), (2, 1135)])
      DiaperChange(
        meta('jc$i', at: day(0, 0, m)),
        childId: 'lou',
        startedAt: day(0, 0, m),
        pee: true,
      ),
    SleepSession(
      meta('jd', at: day(0, 15, 50)),
      childId: 'lou',
      startedAt: day(0, 15, 50),
      endedAt: day(0, 16, 40),
    ),
    // Les jours d'avant, un peu différents les uns des autres.
    for (var d = 1; d <= 6; d++) ...[
      for (final (i, m) in const [175, 425, 660, 865, 1125, 1235].indexed)
        BottleFeed(
          meta('p$d-b$i', at: day(-d, 0, m)),
          childId: 'lou',
          startedAt: day(-d, 0, m + (d * 17 + i * 11) % 35),
          drunkMl: 120 + (d + i) % 3 * 30,
        ),
      for (final (i, (a, b)) in const [
        (540, 625),
        (765, 890),
        (985, 1030),
        (1265, 1610),
        (1640, 1850),
      ].indexed)
        SleepSession(
          meta('p$d-s$i', at: day(-d, 0, a)),
          childId: 'lou',
          startedAt: day(-d, 0, a + (d * 13 + i * 7) % 25),
          endedAt: day(-d, 0, b + (d * 9 + i * 5) % 25),
        ),
      for (final (i, m) in const [180, 430, 640, 900, 1130].indexed)
        if ((d + i) % 6 != 0)
          DiaperChange(
            meta('p$d-c$i', at: day(-d, 0, m)),
            childId: 'lou',
            startedAt: day(-d, 0, m + (d * 7 + i * 13) % 30),
            pee: true,
            stool: i == 1,
          ),
    ],
  ];
  for (final j in journal) {
    if (!j.startedAt.isAfter(now)) {
      await f.collection('journal').doc(j.id).set(j.toMap());
    }
  }
  await f.collection('members').doc('maman').set(me.toMap());
  await f.collection('members').doc('papa').set(_papa(now).toMap());
  if (asGuest) {
    final guest = AppSession(
      firestore: db,
      familyId: familyId,
      me: sarah,
      drafts: session.drafts,
      errors: session.errors,
      ai: session.ai,
      clock: session.clock,
    );
    guest.selectedChildId.value = 'lou';
    return guest;
  }
  session.selectedChildId.value = 'lou';
  return session;
}

Member _papa(DateTime now) => Member(
  uid: 'papa',
  displayName: 'Papa',
  role: ParentRole.papa,
  colorValue: 0xFF4E8FB8,
  joinedAt: now,
);

/// Personnes qu'on peut incarner dans la démo (bouton Maman / Papa / Nounou).
const demoPeople = ['maman', 'papa', 'sarah'];

String demoPersonLabel(String uid) => switch (uid) {
  'papa' => 'Papa',
  'sarah' => 'Nounou',
  _ => 'Maman',
};

Color demoPersonColor(String uid) => switch (uid) {
  'papa' => const Color(0xFF4E8FB8),
  'sarah' => const Color(0xFFC9A27E),
  _ => const Color(0xFF87A96B),
};

/// La même famille de démo, vue par une autre personne : les données sont
/// partagées, comme entre les vrais téléphones des parents.
Future<AppSession> demoSessionAs(AppSession base, String uid) async {
  final now = base.clock();
  final doc = await base.firestore
      .collection('families')
      .doc(base.familyId)
      .collection('members')
      .doc(uid)
      .get();
  final me = doc.exists
      ? Member.fromMap(uid, doc.data()!)
      : (uid == 'papa' ? _papa(now) : base.me);
  final s = AppSession(
    firestore: base.firestore,
    familyId: base.familyId,
    me: me,
    drafts: base.drafts,
    errors: base.errors,
    ai: base.ai,
    clock: base.clock,
  );
  s.selectedChildId.value = base.selectedChildId.value ?? 'lou';
  return s;
}
