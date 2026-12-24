import 'dart:typed_data';

import 'dictation.dart';
import 'kokoon_ai.dart';

/// IA de démonstration : réponses d'exemple, sans réseau.
class DemoAi implements KokoonAi {
  @override
  Future<AiConsultation> summarizeConsultation({
    required Uint8List audio,
    required String mime,
    required Map<String, String> questions,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    var minute = 2;
    return AiConsultation(
      answers: [
        for (final e in questions.entries)
          AiAnswer(
            questionId: e.key,
            answer: demoDoctorAnswer(e.value),
            quote:
                '(0${minute++}:${(17 * minute) % 60 < 10 ? '0' : ''}${(17 * minute) % 60})',
          ),
      ],
      weightKg: 6.42,
      heightCm: 63,
      headCm: 41.5,
      conclusion: 'Bonne croissance, sur sa courbe. Développement conforme à l’âge (exemple).',
      instructions: 'Vitamine D tous les jours. Prochain RDV dans 2 mois avec les vaccins (exemple).',
      summary:
          'Pesée et mesures, ${questions.length} question${questions.length > 1 ? 's' : ''} abordée${questions.length > 1 ? 's' : ''}, examen normal (exemple).',
    );
  }

  @override
  Future<List<AiMedication>> readPrescription(
    Uint8List image,
    String mime,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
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
  Future<Dictation> hearJournal({
    required Uint8List audio,
    required String mime,
    required DateTime now,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    String ago(int minutes) {
      final d = now.subtract(Duration(minutes: minutes));
      return '${d.hour}:${d.minute.toString().padLeft(2, '0')}';
    }

    String say(int minutes) {
      final p = ago(minutes).split(':');
      return '${p[0]} h${p[1] == '00' ? '' : ' ${p[1]}'}';
    }

    return readDictation({
      'heard':
          'Lou a bu 120 à ${say(80)}, change à ${say(65)}, et elle dort '
          'depuis ${say(35)}. Il faudra demander quand commencer les purées.',
      'items': [
        {'kind': 'bottle', 'time': ago(80), 'ml': 120},
        {'kind': 'diaper', 'time': ago(65), 'pee': true},
        {'kind': 'sleep', 'time': ago(35)},
        {'kind': 'question', 'text': 'Quand commencer les purées ?'},
      ],
    }, now);
  }

  @override
  Future<AiJournalSummary> summarizeJournal(String facts) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final lines = facts
        .split('\n')
        .where((l) => l.startsWith('- '))
        .map((l) => l.substring(2))
        .take(6)
        .toList();
    return AiJournalSummary(
      summary: lines.isEmpty
          ? 'Peu de choses notées depuis le dernier RDV (exemple).'
          : '${lines.join('.\n')}.\n(Synthèse d’exemple, en démo.)',
      questions: const [
        'Son rythme de repas est-il adapté à son âge ?',
        'Comment l’aider à allonger ses nuits ?',
        'Que surveiller après les vaccins de ce RDV ?',
      ],
    );
  }

  @override
  Future<String> ask(
    String question, {
    required String context,
    required String tone,
    required String name,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return demoAssistantAnswer(question, context: context, tone: tone);
  }
}

/// Réponse d'exemple du médecin, selon le sujet de la question.
String demoDoctorAnswer(String q) {
  final t = q.toLowerCase();
  bool has(List<String> w) => w.any(t.contains);
  if (has(['dort', 'sommeil', 'nuit', 'sieste', 'réveil'])) {
    return 'Les réveils nocturnes sont fréquents à cet âge. Garder un rituel calme et le coucher éveillé.';
  }
  if (has([
    'biberon',
    'lait',
    'mange',
    'repas',
    'diversif',
    'purée',
    'tétée',
  ])) {
    return 'Les quantités sont adaptées. Introduire un nouvel aliment à la fois, sur 3 jours.';
  }
  if (has(['fièvre', 'température', '°'])) {
    return 'Suivre l’ordonnance en cas de fièvre, et rappeler le cabinet au moindre doute (exemple).';
  }
  if (has(['vaccin', 'piqûre'])) {
    return 'Vaccins à jour. Les prochains au prochain RDV, avec le patch posé 1 h avant.';
  }
  if (has(['dent', 'gencive', 'bave'])) {
    return 'Poussée dentaire probable. Anneau de dentition froid, pas de collier d’ambre.';
  }
  if (has(['peau', 'bouton', 'eczéma', 'rougeur', 'plaque'])) {
    return 'Peau sèche : crème émolliente matin et soir, bain court et tiède.';
  }
  if (has(['selle', 'caca', 'constip', 'diarrh', 'couche'])) {
    return 'Transit normal pour son âge. Rappeler si sang dans les selles ou s’il refuse de boire.';
  }
  if (has(['pleur', 'colique', 'ventre', 'gaz'])) {
    return 'Coliques classiques, elles passent vers 3–4 mois. Massage du ventre et portage.';
  }
  if (has(['marche', 'assis', 'quatre pattes', 'parle', 'mot'])) {
    return 'Chaque enfant a son rythme ; rien d’inquiétant à cet âge.';
  }
  return 'Le médecin a répondu que tout était normal et à surveiller simplement (exemple).';
}

/// L'assistant de démonstration : il s'appuie sur le dossier transmis pour
/// répondre à des questions d'organisation, et oriente pour la santé.
String demoAssistantAnswer(
  String question, {
  required String context,
  String tone = 'doux',
}) {
  final t = question.toLowerCase();
  bool has(List<String> w) => w.any(t.contains);
  String line(String prefix) => context
      .split('\n')
      .firstWhere((l) => l.startsWith(prefix), orElse: () => '');
  final kid =
      RegExp(r'Enfant : ([^,]+)').firstMatch(context)?.group(1) ??
      'votre enfant';

  if (has([
    'urgence',
    'respire',
    'convuls',
    'inconscient',
    'bleu',
    'malaise',
  ])) {
    return 'Si $kid respire mal, ne réagit plus, convulse ou devient bleu : appelez le 15 tout de suite (bouton SOS en bas). Je ne peux pas évaluer une urgence.';
  }
  if (has(['emporter', 'sac', 'prendre avec'])) {
    return 'Pour le RDV : carnet de santé, carte Vitale et mutuelle, le vaccin sorti du frigo au départ s’il y en a un, une couche et un body de rechange, le doudou, et vos questions (elles sont dans l’app).';
  }
  if (has(['fièvre', 'température', 'chaud'])) {
    return 'Je ne donne pas d’avis médical, mais voici ce qui aide le médecin : notez la température et l’heure dans le journal (bouton Temp.), ce qu’il boit, et son comportement. '
        'Appelez le pédiatre aujourd’hui, ou le 116 117 s’il est fermé, et le 15 si son état change ou si vous êtes inquiet.';
  }
  if (has(['rdv', 'rendez', 'pédiatre', 'médecin', 'prochain'])) {
    final next = line('Prochain RDV');
    return next.isEmpty
        ? 'Aucun RDV n’est prévu pour $kid. Ajoutez-le dans l’onglet RDV : je préparerai les questions et le mémo vaccin.'
        : '$next. Je vous les ressortirai au cabinet, dans le mode Consulter.';
  }
  if (has(['résume', 'resume', 'semaine', 'bilan'])) {
    final m = line('Traitements');
    final week = context
        .split('Journal des 7 derniers jours')
        .last
        .split('\n')
        .where((l) => l.startsWith('- '))
        .take(5);
    return [
      'Cette semaine pour $kid :',
      for (final l in week) '• ${l.substring(2)}',
      if (m.isNotEmpty) '• $m',
      '• ${line('Garde').isEmpty ? 'Garde : à renseigner.' : line('Garde')}',
    ].join('\n');
  }
  if (has(['traitement', 'médicament', 'dose', 'sirop', 'doliprane'])) {
    final m = line('Traitements');
    return m.isEmpty
        ? 'Aucun traitement en cours pour $kid. Après un RDV, photographiez l’ordonnance : je propose le planning des prises.'
        : '$m Chaque prise se coche une fois pour toute la famille, pas de double dose possible.';
  }
  if (has(['allerg'])) {
    final a = line('Allergies');
    return a.isEmpty ? 'Aucune allergie notée dans le dossier de $kid.' : a;
  }
  if (has(['garde', 'crèche', 'nounou', 'mamie', 'dépose', 'récup'])) {
    final g = line('Garde');
    return '${g.isEmpty ? 'Garde non renseignée.' : g} Le calendrier montre qui dépose et qui récupère, et je vous rappelle l’heure de partir.';
  }
  if (has(['dort', 'sommeil', 'nuit', 'sieste'])) {
    return 'Notez les dodos et réveils avec le bouton Dodo du journal : en quelques jours, je vous montrerai le rythme de $kid à montrer au pédiatre.';
  }
  if (has(['mange', 'biberon', 'repas', 'lait', 'diversif'])) {
    return 'Le bouton Repas du journal garde quantités et heures. C’est une bonne question pour le pédiatre : je l’ajoute à la liste du prochain RDV ?';
  }
  if (has(['vaccin'])) {
    return 'Le carnet de vaccins est dans Dossier > Vaccins. La veille d’un RDV avec vaccin, je rappelle le patch (45 min à 1 h avant) et de sortir le vaccin du frigo.';
  }
  if (has(['poids', 'taille', 'courbe', 'grandit', 'mesure'])) {
    return 'La courbe OMS de $kid est dans Dossier > Croissance. Ajoutez une mesure à la roue, sans clavier : je calcule le percentile.';
  }
  if (has(['merci', 'super', 'top'])) {
    return 'Avec plaisir ! 🌱 Je reste là.';
  }
  return 'Je peux vous aider à préparer le prochain RDV, suivre les traitements, la garde, le journal ou les vaccins de $kid. '
      'Pour une question de santé, notez-la pour le pédiatre, et en cas d’inquiétude appelez-le ou le 15.';
}
