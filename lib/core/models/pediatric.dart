import 'entity.dart';

enum PractitionerKind {
  pediatre,
  medecinTraitant,
  pmi,
  orl,
  kine,
  dermatologue,
  urgences,
  autre,
}

extension PractitionerKindLabel on PractitionerKind {
  String get label => switch (this) {
    PractitionerKind.pediatre => 'Pédiatre',
    PractitionerKind.medecinTraitant => 'Médecin traitant',
    PractitionerKind.pmi => 'PMI',
    PractitionerKind.orl => 'ORL',
    PractitionerKind.kine => 'Kiné',
    PractitionerKind.dermatologue => 'Dermatologue',
    PractitionerKind.urgences => 'Urgences',
    PractitionerKind.autre => 'Autre',
  };
}

/// `practitioners`
class Practitioner extends Entity {
  const Practitioner(
    super.meta, {
    required this.name,
    this.kind = PractitionerKind.pediatre,
    this.phone,
    this.address,
  });
  final String name;
  final PractitionerKind kind;
  final String? phone;
  final String? address;

  @override
  Map<String, Object?> toFields() => {
    'name': name,
    'kind': kind.name,
    'phone': phone,
    'address': address,
  };

  static Practitioner fromMap(EntityMeta meta, Map<String, Object?> m) =>
      Practitioner(
        meta,
        name: m['name'] as String? ?? '',
        kind: readEnum(
          PractitionerKind.values,
          m['kind'],
          PractitionerKind.autre,
        ),
        phone: m['phone'] as String?,
        address: m['address'] as String?,
      );
}

enum AppointmentReason { visiteObligatoire, vaccin, symptome, suivi, autre }

enum AppointmentStatus { planned, done, cancelled }

/// `appointments`
class Appointment extends Entity {
  const Appointment(
    super.meta, {
    required this.childId,
    required this.scheduledAt,
    this.practitionerId,
    this.reason = AppointmentReason.suivi,
    this.reasonDetail,
    this.status = AppointmentStatus.planned,
    this.withVaccine = false,
    this.escortUid,
    this.prepDone = const [],
  });

  final String childId;
  final DateTime scheduledAt;
  final String? practitionerId;
  final AppointmentReason reason;
  final String? reasonDetail;
  final AppointmentStatus status;

  /// RDV avec vaccin : mémo patchs anesthésiants et vaccins à sortir du frigo.
  final bool withVaccine;

  /// Membre qui accompagne l'enfant (null = un parent, non précisé).
  final String? escortUid;

  /// Éléments du mémo « Avant de partir » déjà cochés (partagés entre parents).
  final List<String> prepDone;

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'scheduledAt': writeDate(scheduledAt),
    'practitionerId': practitionerId,
    'reason': reason.name,
    'reasonDetail': reasonDetail,
    'status': status.name,
    'withVaccine': withVaccine,
    'escortUid': escortUid,
    'prepDone': prepDone,
  };

  static Appointment fromMap(EntityMeta meta, Map<String, Object?> m) =>
      Appointment(
        meta,
        childId: m['childId'] as String? ?? '',
        scheduledAt: readDate(m['scheduledAt']) ?? meta.createdAt,
        practitionerId: m['practitionerId'] as String?,
        reason: readEnum(
          AppointmentReason.values,
          m['reason'],
          AppointmentReason.autre,
        ),
        reasonDetail: m['reasonDetail'] as String?,
        status: readEnum(
          AppointmentStatus.values,
          m['status'],
          AppointmentStatus.planned,
        ),
        withVaccine: m['withVaccine'] == true,
        escortUid: m['escortUid'] as String?,
        prepDone: readStrings(m['prepDone']),
      );
}

enum QuestionCategory {
  alimentation,
  sommeil,
  peau,
  digestion,
  respiration,
  comportement,
  vaccins,
  croissance,
  traitement,
  autre,
}

extension QuestionCategoryLabel on QuestionCategory {
  String get label => switch (this) {
    QuestionCategory.alimentation => 'Alimentation',
    QuestionCategory.sommeil => 'Sommeil',
    QuestionCategory.peau => 'Peau',
    QuestionCategory.digestion => 'Digestion',
    QuestionCategory.respiration => 'Respiration',
    QuestionCategory.comportement => 'Comportement',
    QuestionCategory.vaccins => 'Vaccins',
    QuestionCategory.croissance => 'Croissance',
    QuestionCategory.traitement => 'Traitement',
    QuestionCategory.autre => 'Autre',
  };
}

/// pending = en attente ; asked = posée (réponse notée) ; postponed = reportée au RDV suivant.
enum QuestionStatus { pending, asked, postponed }

/// `questions` : la boîte à questions pour le pédiatre.
class PediatricQuestion extends Entity {
  const PediatricQuestion(
    super.meta, {
    required this.childId,
    required this.text,
    this.category = QuestionCategory.autre,
    this.important = false,
    this.status = QuestionStatus.pending,
    this.answer,
    this.appointmentId,
    this.journalEntryIds = const [],
  });

  final String childId;
  final String text;
  final QuestionCategory category;
  final bool important;
  final QuestionStatus status;
  final String? answer;

  /// RDV auquel la question est rattachée (null = prochain RDV).
  final String? appointmentId;

  /// Événements du journal joints (ex. « régurgitation après le biberon de 14h »).
  final List<String> journalEntryIds;

  bool get isOpen => status != QuestionStatus.asked;

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'text': text,
    'category': category.name,
    'important': important,
    'status': status.name,
    'answer': answer,
    'appointmentId': appointmentId,
    'journalEntryIds': journalEntryIds,
  };

  static PediatricQuestion fromMap(EntityMeta meta, Map<String, Object?> m) =>
      PediatricQuestion(
        meta,
        childId: m['childId'] as String? ?? '',
        text: m['text'] as String? ?? '',
        category: readEnum(
          QuestionCategory.values,
          m['category'],
          QuestionCategory.autre,
        ),
        important: m['important'] == true,
        status: readEnum(
          QuestionStatus.values,
          m['status'],
          QuestionStatus.pending,
        ),
        answer: m['answer'] as String?,
        appointmentId: m['appointmentId'] as String?,
        journalEntryIds: readStrings(m['journalEntryIds']),
      );
}

/// Accord du médecin pour enregistrer la consultation.
enum RecordingConsent { notAsked, accepted, refused }

/// `consultations/{appointmentId}` : la consultation et son compte-rendu.
///
/// Créé au début du mode consultation (étape « accord »), complété au cabinet
/// puis après le RDV : les mesures et réponses peuvent rester vides et être
/// ajoutées plus tard. Le compte-rendu est « à compléter » tant qu'il n'est pas
/// validé par un parent.
class ConsultationReport extends Entity {
  const ConsultationReport(
    super.meta, {
    required this.childId,
    this.consent = RecordingConsent.notAsked,
    this.startedAt,
    this.endedAt,
    this.recordedSeconds = 0,
    this.weightKg,
    this.heightCm,
    this.headCm,
    this.conclusion,
    this.instructions,
    this.validated = false,
  });

  /// Même identifiant que le RDV.
  String get appointmentId => id;
  final String childId;
  final RecordingConsent consent;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final int recordedSeconds;
  final double? weightKg;
  final double? heightCm;
  final double? headCm;
  final String? conclusion;
  final String? instructions;
  final bool validated;

  bool get inProgress => startedAt != null && endedAt == null;
  bool get missingMeasures =>
      weightKg == null || heightCm == null || headCm == null;

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'consent': consent.name,
    'startedAt': writeDate(startedAt),
    'endedAt': writeDate(endedAt),
    'recordedSeconds': recordedSeconds,
    'weightKg': weightKg,
    'heightCm': heightCm,
    'headCm': headCm,
    'conclusion': conclusion,
    'instructions': instructions,
    'validated': validated,
  };

  static ConsultationReport fromMap(EntityMeta meta, Map<String, Object?> m) =>
      ConsultationReport(
        meta,
        childId: m['childId'] as String? ?? '',
        consent: readEnum(
          RecordingConsent.values,
          m['consent'],
          RecordingConsent.notAsked,
        ),
        startedAt: readDate(m['startedAt']),
        endedAt: readDate(m['endedAt']),
        recordedSeconds: readInt(m['recordedSeconds']) ?? 0,
        weightKg: readDouble(m['weightKg']),
        heightCm: readDouble(m['heightCm']),
        headCm: readDouble(m['headCm']),
        conclusion: m['conclusion'] as String?,
        instructions: m['instructions'] as String?,
        validated: m['validated'] == true,
      );
}

/// `treatments` : traitement prescrit, avec rappels de prise partagés.
class Treatment extends Entity {
  const Treatment(
    super.meta, {
    required this.childId,
    required this.medication,
    required this.dose,
    required this.everyHours,
    required this.startDate,
    this.endDate,
    this.appointmentId,
    this.prescriptionEvidenceId,
  });

  final String childId;
  final String medication;
  final String dose;

  /// Fréquence : une prise toutes les N heures.
  final double everyHours;
  final DateTime startDate;
  final DateTime? endDate;
  final String? appointmentId;

  /// Photo de l'ordonnance (ClinicalEvidence).
  final String? prescriptionEvidenceId;

  bool isActiveAt(DateTime now) =>
      !now.isBefore(startDate) && (endDate == null || now.isBefore(endDate!));

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'medication': medication,
    'dose': dose,
    'everyHours': everyHours,
    'startDate': writeDate(startDate),
    'endDate': writeDate(endDate),
    'appointmentId': appointmentId,
    'prescriptionEvidenceId': prescriptionEvidenceId,
  };

  static Treatment fromMap(EntityMeta meta, Map<String, Object?> m) =>
      Treatment(
        meta,
        childId: m['childId'] as String? ?? '',
        medication: m['medication'] as String? ?? '',
        dose: m['dose'] as String? ?? '',
        everyHours: readDouble(m['everyHours']) ?? 24,
        startDate: readDate(m['startDate']) ?? meta.createdAt,
        endDate: readDate(m['endDate']),
        appointmentId: m['appointmentId'] as String?,
        prescriptionEvidenceId: m['prescriptionEvidenceId'] as String?,
      );
}

/// `vaccinations`
class Vaccination extends Entity {
  const Vaccination(
    super.meta, {
    required this.childId,
    required this.name,
    required this.date,
    this.lot,
    this.labelEvidenceId,
    this.nextBoosterDate,
  });
  final String childId;
  final String name;
  final DateTime date;
  final String? lot;
  final String? labelEvidenceId;
  final DateTime? nextBoosterDate;

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'name': name,
    'date': writeDate(date),
    'lot': lot,
    'labelEvidenceId': labelEvidenceId,
    'nextBoosterDate': writeDate(nextBoosterDate),
  };

  static Vaccination fromMap(EntityMeta meta, Map<String, Object?> m) =>
      Vaccination(
        meta,
        childId: m['childId'] as String? ?? '',
        name: m['name'] as String? ?? '',
        date: readDate(m['date']) ?? meta.createdAt,
        lot: m['lot'] as String?,
        labelEvidenceId: m['labelEvidenceId'] as String?,
        nextBoosterDate: readDate(m['nextBoosterDate']),
      );
}

/// `growth` : mesures (à la maison ou au cabinet).
class GrowthMeasurement extends Entity {
  const GrowthMeasurement(
    super.meta, {
    required this.childId,
    required this.measuredAt,
    this.weightKg,
    this.heightCm,
    this.headCm,
    this.appointmentId,
  });
  final String childId;
  final DateTime measuredAt;
  final double? weightKg;
  final double? heightCm;
  final double? headCm;
  final String? appointmentId;

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'measuredAt': writeDate(measuredAt),
    'weightKg': weightKg,
    'heightCm': heightCm,
    'headCm': headCm,
    'appointmentId': appointmentId,
  };

  static GrowthMeasurement fromMap(EntityMeta meta, Map<String, Object?> m) =>
      GrowthMeasurement(
        meta,
        childId: m['childId'] as String? ?? '',
        measuredAt: readDate(m['measuredAt']) ?? meta.createdAt,
        weightKg: readDouble(m['weightKg']),
        heightCm: readDouble(m['heightCm']),
        headCm: readDouble(m['headCm']),
        appointmentId: m['appointmentId'] as String?,
      );
}
