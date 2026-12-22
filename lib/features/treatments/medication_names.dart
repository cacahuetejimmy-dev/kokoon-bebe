/// Noms de médicaments courants en pédiatrie (France), pour aller plus vite
/// à la saisie. Simple aide à l'orthographe : la dose vient toujours de
/// l'ordonnance ou du pharmacien.
const commonMedications = <String>[
  'Doliprane (paracétamol) sirop',
  'Doliprane (paracétamol) suppositoire',
  'Dafalgan (paracétamol)',
  'Efferalgan (paracétamol)',
  'Paracétamol',
  'Advil (ibuprofène) sirop',
  'Nurofen (ibuprofène)',
  'Ibuprofène',
  'Amoxicilline',
  'Clamoxyl (amoxicilline)',
  'Augmentin (amoxicilline + acide clavulanique)',
  'Orelox (cefpodoxime)',
  'Zithromax (azithromycine)',
  'Josacine (josamycine)',
  'Clarithromycine',
  'Oracilline (pénicilline V)',
  'Célestène (bétaméthasone)',
  'Solupred (prednisolone)',
  'Ventoline (salbutamol)',
  'Flixotide (fluticasone)',
  'Bécotide (béclométasone)',
  'Smecta (diosmectite)',
  'Tiorfan (racécadotril)',
  'Adiaril (soluté de réhydratation)',
  'Fanolyte (soluté de réhydratation)',
  'Gaviscon',
  'Gélopectose',
  'Débridat (trimébutine)',
  'Movicol enfant (macrogol)',
  'Forlax (macrogol)',
  'Microlax',
  'Lactulose',
  'ZymaD (vitamine D)',
  'Uvédose (vitamine D)',
  'Adrigyl (vitamine D)',
  'Zymafluor (fluor)',
  'Ferrostrane (fer)',
  'Physiomer',
  'Prorhinel',
  'Sérum physiologique',
  'Aerius (desloratadine) sirop',
  'Zyrtec (cétirizine)',
  'Polaramine (dexchlorphéniramine)',
  'Daktarin gel buccal (miconazole)',
  'Fungizone (amphotéricine B)',
  'Tobrex collyre (tobramycine)',
  'Rifamycine collyre',
  'Dacryosérum',
  'Fucidine crème (acide fusidique)',
  'Bepanthen',
  'Mitosyl',
  'Cicalfate',
  'Dexeryl',
  'Hydrocortisone crème',
  'Homéoplasmine',
  'Spasfon',
];

String _fold(String s) {
  const from = 'àâäéèêëîïôöùûüçœ';
  const to = 'aaaeeeeiioouuuco';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final c = String.fromCharCode(r);
    final i = from.indexOf(c);
    b.write(i < 0 ? c : to[i]);
  }
  return b.toString();
}

/// Propositions pour ce qui est tapé : d'abord les médicaments déjà
/// utilisés dans la famille, puis la liste courante. Le début du nom (ou de
/// la molécule entre parenthèses) passe avant le reste.
List<String> suggestMedications(
  String typed, {
  Iterable<String> known = const [],
  int max = 6,
}) {
  final q = _fold(typed.trim());
  if (q.length < 2) return const [];
  final seen = <String>{};
  final starts = <String>[];
  final contains = <String>[];
  for (final name in [...known, ...commonMedications]) {
    final f = _fold(name);
    if (f == q || !seen.add(f)) continue;
    final words = f.split(RegExp(r'[\s(+]+'));
    if (words.any((w) => w.startsWith(q))) {
      starts.add(name);
    } else if (f.contains(q)) {
      contains.add(name);
    }
  }
  return [...starts, ...contains].take(max).toList();
}
