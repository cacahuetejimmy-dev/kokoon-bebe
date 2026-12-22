import 'dart:convert';
import 'dart:typed_data';

/// Réponse proposée par l'IA pour une question posée au pédiatre.
class AiAnswer {
  const AiAnswer({required this.questionId, required this.answer, this.quote});
  final String questionId;
  final String answer;
  final String? quote;
}

/// Résumé d'une consultation enregistrée, à valider par les parents.
class AiConsultation {
  const AiConsultation({
    this.answers = const [],
    this.weightKg,
    this.heightCm,
    this.headCm,
    this.conclusion,
    this.instructions,
    this.summary,
  });
  final List<AiAnswer> answers;
  final double? weightKg;
  final double? heightCm;
  final double? headCm;
  final String? conclusion;
  final String? instructions;
  final String? summary;

  static AiConsultation fromJson(Map<String, dynamic> j) => AiConsultation(
    answers: [
      for (final a in (j['answers'] as List? ?? const []))
        if (a is Map &&
            a['questionId'] is String &&
            (a['answer'] as String?)?.isNotEmpty == true)
          AiAnswer(
            questionId: a['questionId'] as String,
            answer: a['answer'] as String,
            quote: a['quote'] as String?,
          ),
    ],
    weightKg: (j['weightKg'] as num?)?.toDouble(),
    heightCm: (j['heightCm'] as num?)?.toDouble(),
    headCm: (j['headCm'] as num?)?.toDouble(),
    conclusion: j['conclusion'] as String?,
    instructions: j['instructions'] as String?,
    summary: j['summary'] as String?,
  );
}

/// Un médicament lu sur une ordonnance.
class AiMedication {
  const AiMedication({
    required this.name,
    required this.dose,
    this.slots = const [],
    this.days,
    this.notes,
    this.uncertain = const [],
  });
  final String name;
  final String dose;

  /// matin, midi, gouter, soir, coucher.
  final List<String> slots;

  /// Durée en jours (null = au long cours ou non lisible).
  final int? days;
  final String? notes;

  /// Mots mal lus, à vérifier.
  final List<String> uncertain;

  static AiMedication fromJson(Map<String, dynamic> j) => AiMedication(
    name: j['name'] as String? ?? '',
    dose: j['dose'] as String? ?? '',
    slots: [for (final s in (j['slots'] as List? ?? const [])) '$s'],
    days: (j['days'] as num?)?.toInt(),
    notes: j['notes'] as String?,
    uncertain: [for (final s in (j['uncertain'] as List? ?? const [])) '$s'],
  );
}

/// Ce que l'IA sait faire dans Kokoon. Elle propose, les parents valident.
/// Jamais de diagnostic.
abstract class KokoonAi {
  Future<AiConsultation> summarizeConsultation({
    required Uint8List audio,
    required String mime,
    required Map<String, String> questions,
  });

  Future<List<AiMedication>> readPrescription(Uint8List image, String mime);

  /// Synthèse du journal depuis le dernier RDV, pour préparer le prochain.
  Future<AiJournalSummary> summarizeJournal(String facts);

  /// Question libre à l'assistant, avec le contexte de la famille.
  Future<String> ask(
    String question, {
    required String context,
    required String tone,
    required String name,
  });
}

class AiJournalSummary {
  const AiJournalSummary({required this.summary, this.questions = const []});
  final String summary;
  final List<String> questions;

  factory AiJournalSummary.fromJson(Map<String, dynamic> j) => AiJournalSummary(
    summary: (j['summary'] as String? ?? '').trim(),
    questions: [
      for (final q in (j['questions'] as List? ?? const []))
        if (q is String && q.trim().isNotEmpty) q.trim(),
    ],
  );
}

const journalSummaryPrompt = '''
Voici ce que des parents ont noté dans le journal de leur bébé depuis le dernier rendez-vous chez le pédiatre.
Fais-en une synthèse factuelle pour les aider à préparer le prochain RDV.
Renvoie uniquement un objet JSON :
{"summary":"5 à 8 lignes courtes : rythme des repas, sommeil, couches, températures, médicaments, mesures, avec les chiffres. Signale ce qui change ou sort de l'habitude, sans l'interpréter.",
"questions":["3 à 5 questions courtes que les parents pourraient poser au pédiatre, tirées de ces faits"]}
Ne pose aucun diagnostic, ne dis jamais si c'est normal ou inquiétant, ne propose aucun traitement : c'est le pédiatre qui jugera.
N'invente aucun chiffre qui n'est pas dans les notes.''';

const kokoonSafety =
    'Tu es un assistant d’organisation pour des parents. Tu ne poses jamais de diagnostic, '
    'ne proposes jamais de traitement ni de dose, et pour toute inquiétude de santé tu renvoies '
    'vers le pédiatre, le 15 (urgence) ou le 116 117 (médecin de garde). Réponds en français.';

/// Extrait l'objet JSON d'une réponse (même entourée de ```json).
Map<String, dynamic> parseJsonObject(String text) {
  final start = text.indexOf('{');
  final end = text.lastIndexOf('}');
  if (start < 0 || end <= start) return const {};
  return (jsonDecode(text.substring(start, end + 1)) as Map)
      .cast<String, dynamic>();
}
