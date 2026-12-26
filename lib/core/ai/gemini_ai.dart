import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import 'dictation.dart';
import 'koko_guard.dart';
import 'kokoon_ai.dart';

/// Gemini via Firebase AI Logic (Gemini Developer API, utilisable en forfait
/// gratuit Spark). À activer une fois dans la console Firebase.
class GeminiAi implements KokoonAi {
  GeminiAi({this.model = 'gemini-3.5-flash-lite'});
  final String model;

  GenerativeModel _model({bool json = false, String? system}) =>
      FirebaseAI.googleAI().generativeModel(
        model: model,
        systemInstruction: Content.system(system ?? kokoonSafety),
        generationConfig: GenerationConfig(
          temperature: 0.2,
          responseMimeType: json ? 'application/json' : null,
        ),
      );

  @override
  Future<AiConsultation> summarizeConsultation({
    required Uint8List audio,
    required String mime,
    required Map<String, String> questions,
  }) async {
    final prompt =
        '''
Voici l’enregistrement d’une consultation pédiatrique et les questions que les parents voulaient poser :
${jsonEncode(questions)}
Écoute l’audio et renvoie uniquement un objet JSON :
{"answers":[{"questionId":"…","answer":"réponse du médecin, résumée","quote":"phrase entendue, avec l’horodatage mm:ss"}],
 "weightKg":nombre|null,"heightCm":nombre|null,"headCm":nombre|null,
 "conclusion":"ce que le médecin conclut, avec ses mots"|null,
 "instructions":"consignes données (traitement, examens, prochain RDV)"|null,
 "summary":"résumé de la consultation en 5 lignes maximum"}
N’invente rien : si une réponse ou une mesure n’est pas dite, mets null ou omets-la.
Ne rapporte que ce que dit le médecin : une supposition des parents n’est ni une réponse ni une conclusion.
N’ajoute aucun avis, cause ou conseil de ta part. Recopie une dose seulement si le médecin la dit clairement ; si elle est mal audible, écris « dose à vérifier sur l’ordonnance ».''';
    final r = await _model(json: true).generateContent([
      Content.multi([
        TextPart(prompt),
        InlineDataPart(_audioMime(mime), audio),
      ]),
    ]);
    return AiConsultation.fromJson(parseJsonObject(r.text ?? ''));
  }

  @override
  Future<List<AiMedication>> readPrescription(
    Uint8List image,
    String mime,
  ) async {
    const prompt = '''
Lis cette ordonnance (photo, éventuellement manuscrite). Renvoie uniquement un objet JSON :
{"medications":[{"name":"…","dose":"ex. 5 ml, 1 dose-poids","slots":["matin","midi","gouter","soir","coucher"],
"days":nombre|null,"notes":"…"|null,"uncertain":["mots mal lus"]}]}
Recopie fidèlement ce qui est écrit, sans rien ajouter. Mets dans "uncertain" chaque mot dont tu n’es pas sûr.
Ne complète et ne corrige jamais une dose, même si elle te semble incomplète ou étonnante : si elle est absente ou illisible, mets "dose":"" et ajoute "dose" dans "uncertain". Même règle pour les moments de prise et la durée.''';
    final r = await _model(json: true).generateContent([
      Content.multi([const TextPart(prompt), InlineDataPart(mime, image)]),
    ]);
    final j = parseJsonObject(r.text ?? '');
    return [
      for (final m in (j['medications'] as List? ?? const []))
        if (m is Map) AiMedication.fromJson(m.cast<String, dynamic>()),
    ];
  }

  @override
  Future<Dictation> hearJournal({
    required Uint8List audio,
    required String mime,
    required DateTime now,
  }) async {
    String two(int n) => n.toString().padLeft(2, '0');
    final r = await _model(json: true).generateContent([
      Content.multi([
        TextPart(
          '$dictationPrompt\nHeure actuelle : ${two(now.hour)}:${two(now.minute)}.',
        ),
        InlineDataPart(_audioMime(mime), audio),
      ]),
    ]);
    return readDictation(parseJsonObject(r.text ?? ''), now);
  }

  @override
  Future<AiJournalSummary> summarizeJournal(String facts) async {
    final r = await _model(json: true, system: kokoonSafety).generateContent([
      Content.text('$journalSummaryPrompt\n\nNotes :\n$facts'),
    ]);
    final j = AiJournalSummary.fromJson(parseJsonObject(r.text ?? ''));
    return AiJournalSummary(
      summary: factsOnly(j.summary),
      questions: j.questions,
    );
  }

  @override
  Future<String> ask(
    String question, {
    required String context,
    required String tone,
    required String name,
  }) async {
    final r =
        await _model(system: '$kokoRules\nTu t’appelles $name. Ton : $tone.')
            .generateContent([
              Content.text(
                'Contexte de la famille :\n$context\n\nQuestion : $question',
              ),
            ]);
    return r.text?.trim() ?? '';
  }

  String _audioMime(String mime) => mime.contains('webm')
      ? 'audio/webm'
      : (mime.contains('mp4') ? 'audio/mp4' : mime);
}
