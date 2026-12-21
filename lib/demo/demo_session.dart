import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/session.dart';
import '../core/data/draft_service.dart';
import '../core/data/pending_write.dart';
import '../core/models/child.dart';
import '../core/models/entity.dart';
import '../core/models/family.dart';
import '../core/models/pediatric.dart';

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
Future<AppSession> createDemoSession() async {
  final db = FakeFirebaseFirestore();
  final now = DateTime.now();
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
  );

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
      scheduledAt: day(18, 10, 30),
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
  session.selectedChildId.value = 'lou';
  return session;
}
