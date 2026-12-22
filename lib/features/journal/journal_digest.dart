import '../../core/models/journal.dart';
import '../../core/models/measurement.dart';

/// Chiffres du journal sur une période (depuis le dernier RDV).
/// Uniquement des faits notés par la famille : aucune interprétation.
class JournalDigest {
  JournalDigest({required this.from, required this.to, required this.sections});
  final DateTime from;
  final DateTime to;

  /// (titre, lignes) dans l'ordre d'affichage.
  final List<(String, List<String>)> sections;

  int get days {
    final d = to.difference(from).inHours / 24;
    return d < 1 ? 1 : d.round();
  }

  bool get isEmpty => sections.every((s) => s.$2.isEmpty);

  /// Texte brut envoyé à l'IA (sans nom de famille ni adresse).
  String asFacts(String childLine) => [
    childLine,
    'Période : $days jours.',
    for (final (t, lines) in sections)
      if (lines.isNotEmpty) '$t :\n${lines.map((l) => '- $l').join('\n')}',
  ].join('\n');
}

String _n(double v) => v == v.roundToDouble()
    ? v.toStringAsFixed(0)
    : v.toStringAsFixed(1).replaceAll('.', ',');

String _pl(int n, String one, String many) => '$n ${n > 1 ? many : one}';

String _d(DateTime d) => '${d.day}/${d.month}';

String _dur(Duration d) => d.inMinutes < 60
    ? '${d.inMinutes} min'
    : '${d.inHours} h ${(d.inMinutes % 60).toString().padLeft(2, '0')}';

JournalDigest digestJournal({
  required List<JournalEntry> entries,
  required List<Measurement> measures,
  required String childId,
  required DateTime from,
  required DateTime to,
}) {
  final e =
      entries
          .where(
            (x) =>
                x.childId == childId &&
                !x.startedAt.isBefore(from) &&
                x.startedAt.isBefore(to),
          )
          .toList()
        ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  final days = (to.difference(from).inHours / 24).clamp(1, 100000);
  double perDay(num n) => n / days;

  // Alimentation.
  final feeds = e.whereType<FeedingSession>().toList();
  final bottles = e.whereType<BottleFeed>().toList();
  final meals = e.whereType<SolidMeal>().toList();
  final food = <String>[];
  if (feeds.isNotEmpty) {
    final total = feeds.fold(Duration.zero, (a, f) => a + f.totalAt(to));
    final left = feeds.fold(
      Duration.zero,
      (a, f) => a + f.breastAt(Breast.left, to),
    );
    final right = feeds.fold(
      Duration.zero,
      (a, f) => a + f.breastAt(Breast.right, to),
    );
    food.add(
      '${_pl(feeds.length, 'tétée', 'tétées')} (${_n(perDay(feeds.length))} par jour), '
      '${_dur(total ~/ feeds.length)} en moyenne'
      '${left + right > Duration.zero ? ', gauche ${_dur(left)} / droit ${_dur(right)} au total' : ''}',
    );
  }
  if (bottles.isNotEmpty) {
    final ml = bottles.fold(0, (a, b) => a + (b.drunkMl ?? 0));
    final max = bottles
        .map((b) => b.drunkMl ?? 0)
        .fold(0, (a, b) => a > b ? a : b);
    food.add(
      '${_pl(bottles.length, 'biberon', 'biberons')} (${_n(perDay(bottles.length))} par jour), '
      '${_n(perDay(ml))} ml par jour en moyenne, le plus gros $max ml',
    );
  }
  if (meals.isNotEmpty) {
    final names = {for (final m in meals) m.food.toLowerCase()}.toList();
    final refused = meals.where((m) => m.amount == 'Refusé').toList();
    food.add(
      '${_pl(meals.length, 'vrai repas', 'vrais repas')} : ${names.take(8).join(', ')}',
    );
    if (refused.isNotEmpty) {
      food.add(
        'Refusé : ${refused.map((m) => '${m.food} (${_d(m.startedAt)})').join(', ')}',
      );
    }
  }

  // Sommeil.
  final sleep = <String>[];
  final sessions = e.whereType<SleepSession>().toList();
  if (sessions.isNotEmpty) {
    final total = sessions.fold(
      Duration.zero,
      (a, s) => a + ((s.endedAt ?? to).difference(s.startedAt)),
    );
    final longest = sessions
        .map((s) => (s.endedAt ?? to).difference(s.startedAt))
        .fold(Duration.zero, (a, b) => a > b ? a : b);
    final night = sessions.where((s) {
      final h = s.startedAt.hour;
      return h >= 19 || h < 6;
    }).length;
    sleep.add(
      '${_dur(Duration(minutes: (total.inMinutes / days).round()))} de sommeil noté par jour en moyenne',
    );
    sleep.add('Plus long sommeil : ${_dur(longest)}');
    sleep.add(
      '${_pl(sessions.length, 'sommeil noté', 'sommeils notés')}, dont $night le soir ou la nuit',
    );
  }

  // Couches.
  final diaper = <String>[];
  final changes = e.whereType<DiaperChange>().toList();
  if (changes.isNotEmpty) {
    final stools = changes.where((c) => c.stool).toList();
    diaper.add(
      '${_pl(changes.length, 'change', 'changes')} (${_n(perDay(changes.length))} par jour), '
      '${stools.length} avec selles',
    );
    final odd = stools.where(
      (c) => c.stoolAspect != null && c.stoolAspect != StoolAspect.normal,
    );
    for (final c in odd) {
      diaper.add('Selles ${c.stoolAspect!.name} le ${_d(c.startedAt)}');
    }
  }

  // Températures et médicaments.
  final health = <String>[];
  final temps = e.whereType<TemperatureReading>().toList();
  final fever = temps.where((t) => t.celsius >= 38).toList();
  if (temps.isNotEmpty) {
    final max = temps.map((t) => t.celsius).reduce((a, b) => a > b ? a : b);
    health.add(
      '${_pl(temps.length, 'prise de température', 'prises de température')}, maximum ${_n(max)} °C'
      '${fever.isEmpty ? '' : ', ${fever.length} à 38 °C ou plus (${fever.map((t) => _d(t.startedAt)).toSet().join(', ')})'}',
    );
  }
  final meds = e.whereType<MedicationDose>().toList();
  if (meds.isNotEmpty) {
    final byName = <String, int>{};
    for (final m in meds) {
      byName[m.name] = (byName[m.name] ?? 0) + 1;
    }
    health.add(
      'Médicaments notés : ${byName.entries.map((x) => '${x.key} (${x.value} fois)').join(', ')}',
    );
  }

  // Mesures.
  final growth = <String>[];
  final ms =
      measures
          .where(
            (m) =>
                m.childId == childId &&
                !m.takenAt.isBefore(from) &&
                m.takenAt.isBefore(to),
          )
          .toList()
        ..sort((a, b) => a.takenAt.compareTo(b.takenAt));
  final w = ms.where((m) => m.weightKg != null).toList();
  if (w.isNotEmpty) {
    growth.add(
      w.length == 1
          ? 'Poids ${_n(w.first.weightKg!)} kg le ${_d(w.first.takenAt)}'
          : 'Poids : ${_n(w.first.weightKg!)} kg (${_d(w.first.takenAt)}) → ${_n(w.last.weightKg!)} kg (${_d(w.last.takenAt)})',
    );
  }
  final h = ms.where((m) => m.heightCm != null).toList();
  if (h.isNotEmpty) {
    growth.add('Taille ${_n(h.last.heightCm!)} cm le ${_d(h.last.takenAt)}');
  }

  // Observations libres.
  final notes = <String>[
    for (final n in e.whereType<JournalNote>())
      if ((n.comment ?? '').trim().isNotEmpty)
        '${_d(n.startedAt)} : ${n.comment!.trim()}',
    for (final x in e.where((x) => x is! JournalNote))
      if ((x.comment ?? '').trim().isNotEmpty)
        '${_d(x.startedAt)} : ${x.comment!.trim()}',
  ];

  return JournalDigest(
    from: from,
    to: to,
    sections: [
      ('Alimentation', food),
      ('Sommeil', sleep),
      ('Couches', diaper),
      ('Santé', health),
      ('Mesures à la maison', growth),
      ('Observations notées', notes.take(10).toList()),
    ],
  );
}
