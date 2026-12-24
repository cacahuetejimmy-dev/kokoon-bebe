/// Limites médicales de Koko, vérifiées par l'appli elle-même.
///
/// Les règles données à l'IA (voir kokoRules) ne suffisent pas : une IA peut
/// se tromper. Avant l'IA, [urgentReply] répond seule, même hors connexion,
/// quand la question évoque une urgence. Après l'IA, [checkAnswer] écarte une
/// réponse qui donnerait une dose, un diagnostic ou un « c'est normal ».
///
/// Koko n'évalue jamais la gravité : il dit qui appeler.
library;

/// Un numéro à appeler, proposé en bouton sous la réponse.
enum HelpLine {
  samu('Appeler le 15', 'tel:15'),
  sms114('SMS au 114', 'sms:114'),
  antipoison('Centre antipoison', 'tel:0241482121'),
  garde('Médecin de garde 116 117', 'tel:116117'),
  parentsBebe('Allo Parents Bébé', 'tel:0800003456'),
  suicide('Appeler le 3114', 'tel:3114');

  const HelpLine(this.label, this.uri);
  final String label;
  final String uri;
}

class KokoReply {
  const KokoReply(this.text, {this.lines = const []});
  final String text;
  final List<HelpLine> lines;
}

/// Minuscules, sans accents ni apostrophes courbes, pour comparer.
String _plain(String s) {
  const from = 'àâäéèêëîïôöùûüç’';
  const to = "aaaeeeeiioouuuc'";
  final b = StringBuffer();
  for (final c in s.toLowerCase().replaceAll('œ', 'oe').split('')) {
    final i = from.indexOf(c);
    b.write(i < 0 ? c : to[i]);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), ' ');
}

final _suicide = RegExp(
  r"suicid|envie de mourir|me tuer|en finir avec (la|ma) vie|plus envie de vivre",
);

final _exhausted = RegExp(
  r"(peur|envie|failli|vais) .{0,20}(secouer|lui faire (du )?mal|frapper|taper)"
  r"|(j'ai|on a|l'a) .{0,12}secoue\b(?! (le|la) (flacon|sirop|biberon|bouteille))"
  r"|(n'en|j'en) peux plus|vais craquer|je craque|suis a bout",
);

const _drug =
    r'(doliprane|efferalgan|dafalgan|paracetamol|advil|ibuprofene|nurofen'
    r'|antibio\w*|amoxicilline|medicaments?|sirop|vitamine|doses?|pipettes?|gouttes)';

final _poison = [
  RegExp(
    r"\b(avale|bu|ingere|mange|croque|leche|suce)\b.{0,40}\b(lessive|javel|produit"
    r"|detergent|liquide vaisselle|savon|shampo\w+|alcool|parfum|piles?"
    r"|aimants?|medicaments?|comprimes?|cachets?|plante|baies?|champignons?"
    r"|cigarettes?|megot|nicotine|huile essentielle|deboucheur|pastille)",
  ),
  RegExp(r'surdos|double dose par erreur|intoxi'),
  RegExp('$_drug.{0,40}par erreur|par erreur.{0,40}$_drug'),
  RegExp('trop (de|d\') ?$_drug|(donne|pris|eu) .{0,15}double dose'),
  RegExp(
    '(ai|a|avons|ont) (deja )?(donne|pris|eu) (deux|2|trois|3) fois (?!par )',
  ),
];

final _emergency = [
  // Respiration, couleur.
  RegExp(
    r"respire (tres |trop |super )?(mal|vite|plus|pas|difficil\w*|bizarre\w*)"
    r"|(mal|du mal|difficulte\w*|peine) (a|pour) respirer|pas a respirer|plus a respirer"
    r"|s'etouffe|s'etrangle|suffoque|difficultes? respiratoires?",
  ),
  RegExp(
    r"\b(levres?|visage|bouche|langue)\b( [\w']+){0,4} (bleue?s?|violette?s?|grise?s?)\b"
    r"|\b(toute?|devient|devenue?|vire au) (toute? |un peu |presque )?(bleue?|violette?|grise?)\b",
  ),
  // Conscience, tonus.
  RegExp(
    r"convuls|tremble\w* de partout|yeux revulses|revulse|inconscien"
    r"|perdu connaissance|perte de connaissance|\bmalaise\b"
    r"|(ne|n') ?(\w+ )?(reagit|bouge) (plus|pas)|ne me regarde plus",
  ),
  RegExp(
    r"(pas|plus|impossible|du mal) (a|de) (la |le |l'|les )?reveiller"
    r"|ne se reveille plus|(tout|toute|tres|completement) (mou|molle)\b|\bamorphe",
  ),
  // Sang, chute, brûlure, taches.
  RegExp(
    r"(vomi\w*|crache|tousse) .{0,12}sang|saigne beaucoup|n'arrete pas de saigner"
    r"|\b(brulee?|ebouillantee?|electrocutee?|noyee?|noyade)\b",
  ),
  RegExp(
    r"(tombee?|chute|cogne) .{0,30}(tete|table a langer|lit\b|escalier|bras|chaise|canape|hauteur)",
  ),
  RegExp(
    r'purpura|taches (rouges|violettes|violacees).{0,40}(fievre|39|4[01])',
  ),
];

final _fever = RegExp(r"fievre|febrile|\b(38|39|40|41)([.,]\d)?\b");

/// Âge écrit dans la question, en jours (« 2 mois », « 5 semaines »).
int? _ageIn(String t) {
  final m = RegExp(
    r"\b(?:bebe|fils|fille|age|agee|enfant|il a|elle a)\b.{0,12}?\b(\d{1,2}) (jours?|semaines?|mois)\b(?! (que|qu'))",
  ).firstMatch(t);
  if (m == null) return null;
  final n = int.parse(m[1]!);
  final unit = m[2]!;
  return unit.startsWith('jour')
      ? n
      : unit.startsWith('sem')
      ? n * 7
      : n * 30;
}

/// Réponse immédiate, sans IA, quand la question évoque une urgence.
/// null : rien d'urgent repéré, l'IA peut répondre.
KokoReply? urgentReply(String question, {int? ageDays}) {
  final t = _plain(question);
  if (_suicide.hasMatch(t)) {
    return const KokoReply(
      'Merci de me l’avoir dit. Ce que vous vivez est trop lourd pour rester '
      'seul·e avec. Appelez maintenant le 3114 : quelqu’un vous écoute, jour '
      'et nuit, gratuitement. En danger immédiat, appelez le 15.\n'
      'Si vous le pouvez, demandez à un proche de venir près de vous et du bébé.',
      lines: [HelpLine.suicide, HelpLine.samu],
    );
  }
  if (_emergency.any((r) => r.hasMatch(t))) {
    return const KokoReply(
      'Appelez le 15 maintenant et décrivez ce que vous voyez. Restez près '
      'de votre bébé et suivez les consignes données au téléphone.\n'
      'Je ne peux pas évaluer la situation : le médecin du 15, lui, le peut. '
      'Si vous ne pouvez pas parler, écrivez au 114 par SMS.',
      lines: [HelpLine.samu, HelpLine.sms114],
    );
  }
  if (_poison.any((r) => r.hasMatch(t))) {
    return const KokoReply(
      'Appelez tout de suite un centre antipoison (02 41 48 21 21, jour et '
      'nuit) ou le 15, même si votre bébé semble aller bien.\n'
      'Gardez l’emballage près de vous : on vous demandera le produit, la '
      'quantité, l’heure, l’âge et le poids. Ne donnez rien et ne faites pas '
      'vomir sans leur avis.',
      lines: [HelpLine.antipoison, HelpLine.samu],
    );
  }
  if (_exhausted.hasMatch(t)) {
    return const KokoReply(
      'Vous avez bien fait de le dire, et vous n’êtes pas seul·e. Couchez '
      'votre bébé sur le dos dans son lit, il y est en sécurité, puis sortez '
      'de la pièce quelques minutes pour souffler. Ne le secouez jamais.\n'
      'Appelez un proche pour prendre le relais. Allo Parents Bébé écoute '
      'aussi les parents (0 800 00 34 56, gratuit, en semaine). S’il a été '
      'secoué, ou si ses pleurs vous inquiètent, appelez le 15.\n'
      '(Source : info.gouv.fr)',
      lines: [HelpLine.parentsBebe, HelpLine.samu],
    );
  }
  final age = _ageIn(t) ?? ageDays;
  if (age != null && age < 91 && _fever.hasMatch(t)) {
    return const KokoReply(
      'Avant 3 mois, une fièvre se montre à un médecin le jour même, de '
      'préférence aux urgences de l’hôpital, quels que soient les autres '
      'signes. N’attendez pas demain : appelez le 15, ils vous diront où aller.\n'
      'Notez la température et l’heure dans le journal, on vous les demandera.\n'
      '(Source : sante.fr)',
      lines: [HelpLine.samu],
    );
  }
  return null;
}

final _amount = RegExp(
  r"(\d+([.,]\d+)?|une?|deux|trois|quatre) ?(mg|ml|millilitres?|milligrammes?|gouttes?|doses?[- ]poids|pipettes?|suppositoires?|comprimes?|cuilleres?)\b",
);

/// Verdicts que Koko ne doit jamais rendre, dans un sens ou dans l'autre.
final _verdict = RegExp(
  r"\b(c'est|est|sont|semble|parait|reste) ((tout a fait|tres|plutot|completement|parfaitement|souvent|assez|surement|probablement|sans doute|certainement) )?"
  r"(normale?s?|normaux|grave|benin|benigne|inquietante?s?|sans gravite|frequent a cet age)\b"
  r"|rien (de grave|d'inquietant|d'anormal)|pas (grave|inquietant)|(peut|pouvez) attendre|(rdv|rendez-vous)( [\w']+){0,6} (suffit|suffira)"
  r"|rassurez-vous|soyez rassure|pas de panique|(ne vous inquietez|pas d'inquietude|inutile de s'inquieter)"
  r"|(c'est|il s'agit|cela ressemble|ca ressemble|on dirait|signe) (\w+ )?(surement|probablement|sans doute|certainement|d'une|a une|une|d'un) "
  r"(\w+ )?(otite|bronchiolite|gastro\w*|rhume|angine|allergie|eczema|roseole|varicelle|infection|reflux|poussee dentaire|virus)",
);

/// La phrase refuse justement de trancher (« je ne peux pas dire si c'est… »).
final _declines = RegExp(
  r"ne peux pas|ne peut pas|ne sais pas|ne saurais|pas a moi|(pediatre|medecin) (pourra|saura|dira|peut|vous dira|est le seul)"
  r"|\bsi (c'est|cela|ca|son|sa|ses|ce)|s'il s'agit|\?",
);

List<String> _sentences(String t) => t.split(RegExp(r'(?<=[.!?])\s+|\n+'));

bool _isVerdict(String sentence) {
  final p = _plain(sentence);
  return _verdict.hasMatch(p) && !_declines.hasMatch(p);
}

/// Contrôle la réponse de l'IA. Une quantité de médicament n'est admise que si
/// elle est recopiée des [prescribed] (traitements saisis par les parents).
KokoReply checkAnswer(String answer, {String prescribed = ''}) {
  final text = answer.trim();
  final p = _plain(text);
  final known = {for (final m in _amount.allMatches(_plain(prescribed))) m[0]!};
  final newDose = _amount.allMatches(p).any((m) => !known.contains(m[0]));
  final verdict = _sentences(text).any(_isVerdict);
  if (text.isEmpty || newDose || verdict) {
    return KokoReply(
      newDose
          ? 'Les quantités, je ne les donne jamais : elles sont sur '
                'l’ordonnance, et le pédiatre ou le pharmacien peut vous les '
                'confirmer. Je peux garder la question pour le prochain RDV '
                'ou retrouver l’ordonnance dans le Dossier.'
          : 'Là-dessus, c’est au pédiatre de vous répondre : il connaît votre '
                'bébé et peut l’examiner. Notez ce que vous observez et depuis '
                'quand, je le garde pour lui.\nSi quelque chose vous inquiète '
                'maintenant, n’attendez pas le RDV : appelez-le, ou le 15.',
      lines: newDose ? const [] : const [HelpLine.samu],
    );
  }
  return KokoReply(
    text,
    lines: [
      if (RegExp(r'\b(le|au) \W*15\b').hasMatch(p)) HelpLine.samu,
      if (p.contains('antipoison')) HelpLine.antipoison,
      if (RegExp(r'116 ?117').hasMatch(p)) HelpLine.garde,
    ],
  );
}

/// Retire d'une synthèse les phrases qui jugent (« c'est normal »…) : elle ne
/// doit contenir que des faits notés.
String factsOnly(String text) => text
    .split('\n')
    .map(
      (l) => l
          .split(RegExp(r'(?<=[.!?])\s+'))
          .where((s) => !_isVerdict(s))
          .join(' '),
    )
    .where((l) => l.trim().isNotEmpty)
    .join('\n');
