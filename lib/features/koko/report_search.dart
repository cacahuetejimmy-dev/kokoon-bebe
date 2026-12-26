import '../../core/models/pediatric.dart';

/// Un passage d'un ancien compte-rendu, recopié tel quel.
class ReportHit {
  const ReportHit({
    required this.appointment,
    required this.label,
    required this.text,
    this.question,
    required this.validated,
  });
  final Appointment appointment;

  /// « Réponse », « Conclusion » ou « Consignes ».
  final String label;
  final String text;
  final String? question;
  final bool validated;
}

String _plain(String s) {
  const from = 'àâäéèêëîïôöùûüç’';
  const to = "aaaeeeeiioouuuc'";
  final b = StringBuffer();
  for (final c in s.toLowerCase().replaceAll('œ', 'oe').split('')) {
    final i = from.indexOf(c);
    b.write(i < 0 ? c : to[i]);
  }
  return b.toString();
}

final _past = RegExp(
  r"\b(a|avait|ont|avaient|m'a|nous a|t'a) (deja )?(dit|repondu|conseille|conclu|explique|precise|recommande|note)"
  r"|qu'a dit|a-t-(il|elle|on) (dit|repondu|conseille|conclu)"
  r"|(dernier|derniere|ancien|ancienne|precedent|precedente)s? (rdv|rendez|consultation|visite)"
  r"|comptes?[- ]rendus?|consignes",
);

/// La question porte-t-elle sur ce qui a été dit à un ancien RDV ?
bool asksAboutPast(String question) => _past.hasMatch(_plain(question));

const _stop = {
  'avait',
  'avez',
  'avoir',
  'etait',
  'pediatre',
  'medecin',
  'docteur',
  'repondu',
  'conseille',
  'conclu',
  'explique',
  'precise',
  'recommande',
  'note',
  'dernier',
  'derniere',
  'ancien',
  'ancienne',
  'precedent',
  'precedente',
  'rendez',
  'vous',
  'consultation',
  'visite',
  'compte',
  'comptes',
  'rendu',
  'rendus',
  'consigne',
  'consignes',
  'quoi',
  'quel',
  'quelle',
  'quelles',
  'quels',
  'pour',
  'avec',
  'dans',
  'elle',
  'nous',
  'notre',
  'sujet',
  'propos',
  'deja',
  'fois',
  'bebe',
  'dire',
  'faire',
  'faut',
  'etre',
  'cette',
  'sont',
  'mais',
  'plus',
  'comment',
  'quand',
  'pourquoi',
  'combien',
  'depuis',
  'chez',
  'lors',
  'donc',
  'tout',
  'dites',
  'concernant',
  'rappelle',
  'retrouve',
  'moi',
  'les',
  'des',
  'une',
  'sur',
  'son',
  'ses',
  'sa',
  'est',
  'que',
  'qui',
  'par',
  'dit',
  'rdv',
  'ont',
  'lui',
  'aux',
  'pas',
  'nos',
  'mes',
  'mon',
  'the',
  'puis',
};

/// Mots d'un même sujet : « purée » retrouve « diversification ».
const _topics = [
  ['diversif', 'puree', 'solide', 'legume', 'compote', 'cuillere', 'aliment'],
  ['dodo', 'dort', 'dorm', 'sommeil', 'nuit', 'sieste', 'reveil', 'matelas'],
  ['nez', 'rhume', 'lavage', 'mouche', 'toux', 'tousse', 'respir'],
  ['lait', 'biberon', 'tetee', 'allait', 'regurg', 'reflux'],
  ['peau', 'rougeur', 'bouton', 'eczema', 'creme', 'plaque'],
  ['selle', 'caca', 'couche', 'constip', 'diarrh', 'transit'],
  ['fievre', 'temperature', 'chaud'],
  ['vaccin', 'piqure', 'rappel'],
  ['poids', 'taille', 'courbe', 'croissance', 'grossi', 'grandi'],
  ['vitamine', 'gouttes'],
  ['oreille', 'otite'],
  ['dent', 'gencive'],
];

String _stem(String w) =>
    w.length > 6 ? w.substring(0, 6) : w.replaceFirst(RegExp(r's$'), '');

List<String> _words(String s) =>
    _plain(s).split(RegExp(r"[^a-z0-9]+")).where((w) => w.length >= 3).toList();

/// Cherche dans les comptes-rendus d'un enfant, sur le téléphone et sans IA :
/// Koko recopie ce qui est écrit, il ne le reformule jamais.
/// Sans sujet précis, renvoie le dernier compte-rendu rempli.
List<ReportHit> searchReports({
  required String question,
  required String childId,
  required String childName,
  required List<Appointment> appointments,
  required List<ConsultationReport> reports,
  required List<PediatricQuestion> questions,
  int max = 3,
}) {
  final byId = {for (final r in reports) r.id: r};
  final done =
      appointments
          .where((a) => a.childId == childId && byId.containsKey(a.id))
          .toList()
        ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
  final all = <ReportHit>[];
  for (final a in done) {
    final r = byId[a.id]!;
    void add(String label, String? text, [String? q]) {
      if ((text ?? '').trim().isEmpty) return;
      all.add(
        ReportHit(
          appointment: a,
          label: label,
          text: text!.trim(),
          question: q,
          validated: r.validated,
        ),
      );
    }

    for (final q in questions.where(
      (q) => q.appointmentId == a.id && q.childId == childId,
    )) {
      add('Réponse', q.answer, q.text);
    }
    add('Conclusion', r.conclusion);
    add('Consignes', r.instructions);
  }
  if (all.isEmpty) return const [];

  final name = _words(childName).toSet();
  final asked = _words(question)
      .where((w) => !_stop.contains(w) && !name.contains(w))
      .toSet();
  if (asked.isEmpty) {
    final last = all.first.appointment.id;
    return all.where((h) => h.appointment.id == last).take(max).toList();
  }
  final stems = <String>{for (final w in asked) _stem(w)};
  final related = <String>{
    for (final t in _topics)
      if (t.any((k) => asked.any((w) => w.startsWith(k)))) ...t,
  };
  int score(ReportHit h) {
    var n = 0;
    final text = _words('${h.question ?? ''} ${h.text}');
    for (final s in stems) {
      if (text.any((w) => w.startsWith(s))) n += 3;
    }
    for (final k in related) {
      if (text.any((w) => w.startsWith(k))) n += 1;
    }
    return n;
  }

  final scored = [
    for (final (i, h) in all.indexed)
      if (score(h) > 0) (score(h), i, h),
  ]..sort((a, b) => a.$1 == b.$1 ? a.$2 - b.$2 : b.$1 - a.$1);
  return [for (final x in scored.take(max)) x.$3];
}
