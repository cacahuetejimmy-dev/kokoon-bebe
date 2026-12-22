import 'dart:typed_data';

import 'kokoon_ai.dart';

/// IA de démonstration : réponses d'exemple, sans réseau.
class DemoAi implements KokoonAi {
  @override
  Future<AiConsultation> summarizeConsultation({
    required Uint8List audio,
    required String mime,
    required Map<String, String> questions,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return AiConsultation(
      answers: [
        for (final e in questions.entries.take(2))
          AiAnswer(
            questionId: e.key,
            answer: 'Réponse d’exemple du médecin pour « ${e.value} ».',
            quote: '« C’est tout à fait normal à cet âge » (03:12)',
          ),
      ],
      weightKg: 6.42,
      heightCm: 63,
      conclusion: 'Bonne croissance, rien d’inquiétant (exemple).',
      instructions: 'Vitamine D à continuer. Prochain RDV à 6 mois (exemple).',
      summary: 'Consultation d’exemple : pesée, questions sur le sommeil et l’alimentation, vaccins à jour.',
    );
  }

  @override
  Future<List<AiMedication>> readPrescription(
    Uint8List image,
    String mime,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return const [
      AiMedication(
        name: 'Amoxicilline 125 mg/5 ml',
        dose: '1 dose-poids',
        slots: ['matin', 'midi', 'soir'],
        days: 6,
        uncertain: ['dose-poids'],
      ),
      AiMedication(
        name: 'Doliprane 2,4 %',
        dose: '1 dose-poids si fièvre',
        notes: 'Maximum 4 fois par jour',
      ),
    ];
  }

  @override
  Future<String> ask(
    String question, {
    required String context,
    required String tone,
    required String name,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return 'Version démo : ici, $name vous répondrait avec Gemini en tenant compte du dossier. '
        'Pour toute inquiétude de santé, appelez le pédiatre ou le 15.';
  }
}
