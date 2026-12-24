/// Repères officiels français donnés par Koko selon l'âge du bébé.
///
/// Uniquement des recommandations publiques vérifiées (sources citées),
/// jamais de diagnostic ni de dose : pour tout ce qui concerne son enfant,
/// c'est le pédiatre qui décide.
class AgeTip {
  const AgeTip(this.fromMonths, this.toMonths, this.text, this.source);

  /// Âge en mois, bornes incluses (toMonths null = sans limite).
  final int fromMonths;
  final int? toMonths;
  final String text;
  final String source;

  bool fits(int months) =>
      months >= fromMonths && (toMonths == null || months <= toMonths!);
}

const ageTips = <AgeTip>[
  AgeTip(
    0,
    24,
    'Pour dormir : sur le dos, à plat, matelas ferme, dans une turbulette '
        'à sa taille. Ni couette, ni oreiller, ni tour de lit avant 2 ans.',
    'sante.fr, prévention de la mort inattendue du nourrisson',
  ),
  AgeTip(
    0,
    6,
    'Les 6 premiers mois, il est recommandé qu’il dorme dans la chambre '
        'des parents, dans son propre lit, pièce vers 18 à 20 °C.',
    'sante.fr, couchage du bébé',
  ),
  AgeTip(
    0,
    6,
    'Cocons et hamacs sont interdits avant 6 mois, et jamais pour la nuit.',
    'sante.fr, couchage du bébé',
  ),
  AgeTip(
    0,
    2,
    'Avant 3 mois, une fièvre se montre à un médecin le jour même, de '
        'préférence aux urgences de l’hôpital, quels que soient les signes.',
    'sante.fr, fièvre de l’enfant',
  ),
  AgeTip(
    0,
    11,
    'Pas de miel avant 1 an, même un peu sur la tétine : risque de '
        'botulisme infantile.',
    'Anses',
  ),
  AgeTip(
    0,
    18,
    'La vitamine D est recommandée chez le nourrisson : sous forme de '
        'médicament prescrit, pas de complément alimentaire. La dose, c’est '
        'le médecin qui la donne.',
    'ANSM et Ordre des pharmaciens',
  ),
  AgeTip(
    3,
    6,
    'La diversification commence jamais avant 4 mois et si possible pas '
        'après 6 mois, très progressivement. Une question à noter pour le '
        'prochain RDV ?',
    'sante.fr (mpedia, Association française de pédiatrie ambulatoire)',
  ),
  AgeTip(
    4,
    12,
    'Après 4 mois, le lait ne couvre plus tous les besoins mais reste très '
        'présent. Le lait de vache est très pauvre en fer : demandez au '
        'pédiatre quand y passer.',
    'sante.fr (mpedia, AFPA)',
  ),
  AgeTip(
    0,
    36,
    'Pas d’écran avant 3 ans, même en bruit de fond : c’est le repère du '
        'carnet de santé depuis janvier 2025.',
    'Ministère de la Santé, juillet 2025',
  ),
  AgeTip(
    36,
    72,
    'Entre 3 et 6 ans, écran seulement exceptionnel, contenu éducatif, '
        'et toujours avec un adulte.',
    'Ministère de la Santé, juillet 2025',
  ),
  AgeTip(
    0,
    null,
    'Chaque enfant avance à son rythme. Le carnet de santé donne des '
        'repères de développement par âge : le pédiatre les regarde avec '
        'vous aux examens.',
    'Carnet de santé',
  ),
];

/// Examens médicaux obligatoires jusqu'à 6 ans (service-public.gouv.fr).
/// (âge de début en jours, âge de fin en jours, libellé)
const _exams = <(int, int, String)>[
  (0, 8, 'dans les 8 jours'),
  (8, 14, 'la 2e semaine'),
  (30, 152, 'entre 1 et 5 mois (5 examens)'),
  (243, 258, 'à 8 mois, avec certificat de santé'),
  (334, 349, 'à 11 mois'),
  (365, 380, 'à 12 mois'),
  (486, 562, 'entre 16 et 18 mois'),
  (699, 760, 'entre 23 et 24 mois, avec certificat de santé'),
  (761, 2190, 'une fois par an entre 2 et 6 ans'),
];

/// Prochain examen obligatoire à prévoir, ou null après 6 ans.
String? nextMandatoryExam(int ageDays) {
  for (final (_, to, label) in _exams) {
    if (ageDays <= to) return label;
  }
  return null;
}

/// Conseils officiels pour cet âge, avec la source.
List<String> ageTipTexts(int months, int ageDays) {
  final out = [
    for (final t in ageTips)
      if (t.fits(months)) '${t.text}\n(Source : ${t.source})',
  ];
  final exam = nextMandatoryExam(ageDays);
  if (exam != null) {
    out.insert(
      0,
      'Prochain examen médical obligatoire : $exam. Pensez à prendre '
      'RDV assez tôt.\n(Source : service-public.gouv.fr)',
    );
  }
  return out;
}
