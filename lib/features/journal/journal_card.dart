import 'dart:async';

import '../coach/coach.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/haptics.dart';
import '../../app/session.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../core/models/journal.dart';
import '../../core/models/transmission.dart';
import '../consultation/measure_sheet.dart';
import '../../app/koko_snack.dart';
import '../moment/day_marks.dart';
import '../moment/day_view.dart';
import 'dictation_panel.dart';

/// Journal du jour sur l'accueil : 4 gros boutons et un résumé replié.
class JournalCard extends StatelessWidget {
  const JournalCard({
    super.key,
    required this.childId,
    this.transmissions = const [],
    this.style = DayStyle.band,
    this.thread,
  });
  final String childId;

  /// Mots de la nounou, repris dans la frise.
  final List<Transmission> transmissions;
  final DayStyle style;

  /// Remplace la frise (fil de la journée).
  final Widget Function(int back, ValueChanged<int> onBack)? thread;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<JournalEntry>>(
      stream: s.journal.watchItems(),
      builder: (context, snap) {
        final now = s.clock();
        final start = DateTime(now.year, now.month, now.day);
        final mine =
            (snap.data ?? const <JournalEntry>[])
                .where((e) => e.childId == childId)
                .toList()
              ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        final today = mine.where((e) => !e.startedAt.isBefore(start)).toList();
        final sleeping = mine
            .whereType<SleepSession>()
            .where((e) => e.endedAt == null)
            .firstOrNull;
        final feeding = mine
            .whereType<FeedingSession>()
            .where((e) => e.endedAt == null)
            .firstOrNull;
        final meals = today.where(isMeal).length;
        final changes = today.whereType<DiaperChange>().length;
        final sleep = sleepBetween(mine, childId, start, now, now);
        final temp = mine.whereType<TemperatureReading>().firstOrNull;
        final values = [
          '$meals',
          sleep.inMinutes < 60
              ? '${sleep.inMinutes} min'
              : '${sleep.inHours} h ${(sleep.inMinutes % 60).toString().padLeft(2, '0')}',
          '$changes',
          temp == null
              ? '–'
              : '${temp.celsius.toStringAsFixed(1).replaceAll('.', ',')}°',
        ];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: _DayPart(
              entries: mine,
              builder: (day, back, onBack, list) => Column(
                children: [
                  ?thread?.call(back, onBack),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                    child: Row(
                      children: [
                        if (feeding == null)
                          Expanded(
                            child: CoachTarget(
                              id: 'j-repas',
                              child: Row(
                                children: [
                                  _Big(
                                    KGlyph.bottle,
                                    'Repas',
                                    () => _meal(context),
                                    value: values[0],
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          // Le chrono de la tétée défile aussi sur l'accueil.
                          Expanded(
                            child: StreamBuilder<int>(
                              stream: Stream.periodic(
                                const Duration(seconds: 1),
                                (i) => i,
                              ),
                              builder: (context, _) => Row(
                                children: [
                                  _Big(
                                    KGlyph.bottle,
                                    'Tétée ${_clock(feeding.totalAt(s.clock()))}',
                                    () => _meal(context),
                                    highlight: true,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        _Big(
                          sleeping == null ? KGlyph.moon : KGlyph.sun,
                          sleeping == null
                              ? 'Dodo'
                              : 'Réveil (${ago(now.difference(sleeping.startedAt))})',
                          () => _sleep(context, sleeping),
                          highlight: sleeping != null,
                          value: values[1],
                        ),
                        _Big(
                          KGlyph.diaper,
                          'Change',
                          () => _diaper(context),
                          value: values[2],
                        ),
                        _Big(
                          KGlyph.thermo,
                          'Temp.',
                          () => _temp(context),
                          value: values[3],
                        ),
                      ],
                    ),
                  ),
                  if (s.ai != null) _DictateButton(childId: childId),
                  if (thread == null)
                    DayView(
                      childId: childId,
                      entries: mine,
                      transmissions: transmissions,
                      back: back,
                      onBack: onBack,
                      style: style,
                    ),
                  ExpansionTile(
                    shape: const Border(),
                    title: Text(
                      back == 0
                          ? 'Journal du jour'
                          : 'Journal du ${frDay(day)}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    children: [
                      if (list.isEmpty)
                        Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text(
                            back == 0
                                ? 'Rien de noté aujourd’hui.'
                                : 'Rien de noté ce jour-là.',
                            style: TextStyle(color: KColors.muted),
                          ),
                        ),
                      for (final e in list)
                        ListTile(
                          dense: true,
                          leading: KBadge(glyphOf(e), size: 38),
                          title: Text(describe(e, now)),
                          subtitle: Text(frTime(e.startedAt)),
                          trailing: IconButton(
                            tooltip: 'Supprimer',
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: Text(
                                    'Supprimer « ${describe(e, now)} » ?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, false),
                                      child: const Text('Non, garder'),
                                    ),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: KColors.alert,
                                      ),
                                      onPressed: () => Navigator.pop(c, true),
                                      child: const Text('Oui, supprimer'),
                                    ),
                                  ],
                                ),
                              );
                              if (ok != true || !context.mounted) return;
                              Haptics.warn(context);
                              s.journal.softDelete(e);
                            },
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static String _clock(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  static String ago(Duration d) => d.inMinutes < 60
      ? '${d.inMinutes} min'
      : '${d.inHours} h ${(d.inMinutes % 60).toString().padLeft(2, '0')}';

  static KGlyph glyphOf(JournalEntry e) => switch (e) {
    BottleFeed() || FeedingSession() => KGlyph.bottle,
    SolidMeal() => KGlyph.bowl,
    SleepSession() => KGlyph.moon,
    DiaperChange() => KGlyph.diaper,
    TemperatureReading() => KGlyph.thermo,
    MedicationDose() => KGlyph.pill,
    JournalNote() => KGlyph.note,
  };

  static String describe(JournalEntry e, DateTime now) =>
      switch (e) {
        BottleFeed(:final drunkMl) =>
          'Biberon${drunkMl == null ? '' : ' · $drunkMl ml'}',
        FeedingSession(:final segments) =>
          'Tétée${segments.isEmpty ? '' : ' · ${segments.map((g) => '${g.breast == Breast.left ? 'G' : 'D'} ${g.durationAt(now).inMinutes} min').join(', ')}'}',
        SleepSession(:final endedAt, :final startedAt) =>
          endedAt == null
              ? 'Dort depuis ${ago(now.difference(startedAt))}'
              : 'Sommeil · ${ago(endedAt.difference(startedAt))}',
        DiaperChange(:final pee, :final stool, :final stoolAspect) => [
          if (pee) 'Pipi',
          if (stool)
            'Selles${stoolAspect == null || stoolAspect == StoolAspect.normal ? '' : ' (${stoolAspect.name})'}',
        ].join(' + ').ifEmpty('Change'),
        TemperatureReading(:final celsius) =>
          '${celsius.toStringAsFixed(1).replaceAll('.', ',')} °C',
        MedicationDose(:final name, :final dose) => '$name · $dose',
        SolidMeal(:final food, :final amount) =>
          'Repas · $food${amount == null ? '' : ' ($amount)'}',
        JournalNote(:final comment) => comment ?? 'Note',
      } +
      (e.comment != null && e is! JournalNote ? ' · ${e.comment}' : '');

  Future<void> _meal(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: KColors.cream,
    builder: (_) => _MealSheet(childId: childId),
  );

  void _sleep(BuildContext context, SleepSession? current) {
    final s = SessionScope.of(context);
    final now = s.clock();
    if (current == null) {
      s.journal.create(
        SleepSession(s.journal.newMeta(), childId: childId, startedAt: now),
      );
    } else {
      s.journal.update(current, {'endedAt': now});
    }
  }

  Future<void> _diaper(BuildContext context) async {
    final s = SessionScope.of(context);
    final r = await showModalBottomSheet<(bool, bool, StoolAspect?)>(
      context: context,
      showDragHandle: true,
      backgroundColor: KColors.cream,
      builder: (_) => const _DiaperSheet(),
    );
    if (r == null) return;
    s.journal.create(
      DiaperChange(
        s.journal.newMeta(),
        childId: childId,
        startedAt: s.clock(),
        pee: r.$1,
        stool: r.$2,
        stoolAspect: r.$3,
      ),
    );
  }

  Future<void> _temp(BuildContext context) async {
    final s = SessionScope.of(context);
    const spec = MeasureSpec(
      field: 'celsius',
      label: 'Température',
      unit: '°C',
      min: 34,
      max: 42,
      step: 0.1,
      decimals: 1,
      fallback: 37,
    );
    final last = (await s.journal.watchItems().first)
        .whereType<TemperatureReading>()
        .where((t) => t.childId == childId)
        .fold<TemperatureReading?>(
          null,
          (a, b) => a == null || b.startedAt.isAfter(a.startedAt) ? b : a,
        );
    if (!context.mounted) return;
    final v = await showMeasureSheet(
      context,
      spec: spec,
      start: last?.celsius ?? 37,
      previous: last?.celsius,
    );
    if (v == null) return;
    s.journal.create(
      TemperatureReading(
        s.journal.newMeta(),
        childId: childId,
        startedAt: s.clock(),
        celsius: v,
      ),
    );
    if (v >= 38 && context.mounted) {
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Température notée'),
          content: Text(
            '${v.toStringAsFixed(1).replaceAll('.', ',')} °C. Avant 3 mois, une fièvre se signale '
            'toujours au pédiatre (ou au 15 s’il est injoignable). En cas de doute, l’onglet SOS '
            'donne les numéros en un geste.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Compris'),
            ),
          ],
        ),
      );
    }
  }
}

/// Le jour affiché par la frise et par la liste.
class _DayPart extends StatefulWidget {
  const _DayPart({required this.entries, required this.builder});
  final List<JournalEntry> entries;
  final Widget Function(
    DateTime day,
    int back,
    ValueChanged<int> onBack,
    List<JournalEntry> list,
  )
  builder;

  @override
  State<_DayPart> createState() => _DayPartState();
}

class _DayPartState extends State<_DayPart> {
  int _back = 0;

  @override
  Widget build(BuildContext context) {
    final now = SessionScope.of(context).clock();
    final day = DateTime(now.year, now.month, now.day - _back);
    final end = dayAfter(day);
    return widget.builder(day, _back, (b) => setState(() => _back = b), [
      for (final e in widget.entries)
        if (!e.startedAt.isBefore(day) && e.startedAt.isBefore(end)) e,
    ]);
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

/// « Dicter à Koko », sous les 4 boutons du journal.
class _DictateButton extends StatelessWidget {
  const _DictateButton({required this.childId});
  final String childId;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(13, 10, 13, 0),
    child: CoachTarget(
      id: 'j-dictee',
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: FilledButton.icon(
          onPressed: () => openDictation(context, childId),
          icon: const Icon(Icons.mic),
          label: const Text('Dicter à Koko'),
        ),
      ),
    ),
  );
}

class _Big extends StatelessWidget {
  const _Big(
    this.glyph,
    this.label,
    this.onTap, {
    this.highlight = false,
    this.value = '',
  });
  final KGlyph glyph;
  final String label;

  /// Le total du jour (ou la dernière mesure), sous le nom.
  final String value;
  final VoidCallback onTap;

  /// En cours (tétée, dodo) : la pastille est cerclée.
  final bool highlight;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(KColors.radius),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(highlight ? 3 : 0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: highlight
                    ? Border.all(color: KColors.sageDark, width: 3)
                    : null,
              ),
              child: KBadge(glyph, size: highlight ? 52 : 64),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: KColors.ink,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              maxLines: 1,
              style: TextStyle(fontSize: 12.5, color: KColors.muted),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MealSheet extends StatefulWidget {
  const _MealSheet({required this.childId});
  final String childId;
  @override
  State<_MealSheet> createState() => _MealSheetState();
}

enum _Meal { tetee, biberon, repas }

class _MealSheetState extends State<_MealSheet> {
  _Meal _type = _Meal.biberon;
  int _ml = 120;
  final _food = TextEditingController();
  String? _amount = 'Tout';
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Le chrono se met à jour chaque seconde pendant une tétée.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _type == _Meal.tetee) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _food.dispose();
    super.dispose();
  }

  void _save() {
    final s = SessionScope.of(context);
    final now = s.clock();
    if (_type == _Meal.biberon) {
      s.journal.create(
        BottleFeed(
          s.journal.newMeta(),
          childId: widget.childId,
          startedAt: now,
          drunkMl: _ml,
        ),
      );
    } else {
      s.journal.create(
        SolidMeal(
          s.journal.newMeta(),
          childId: widget.childId,
          startedAt: now,
          food: _food.text.trim().isEmpty ? 'Repas' : _food.text.trim(),
          amount: _amount,
        ),
      );
    }
    Haptics.success(context);
    Navigator.pop(context);
  }

  // Tétée : un document « en cours » partagé, mis à jour à chaque changement.
  void _startBreast(Breast b, FeedingSession? current) {
    final s = SessionScope.of(context);
    final now = s.clock();
    if (current == null) {
      Haptics.success(context);
      s.journal.create(
        FeedingSession(
          s.journal.newMeta(),
          childId: widget.childId,
          startedAt: now,
          segments: [FeedingSegment(breast: b, start: now)],
        ),
      );
      return;
    }
    Haptics.tap(context);
    final segs = [
      for (final g in current.segments)
        g.end == null
            ? FeedingSegment(breast: g.breast, start: g.start, end: now)
            : g,
      FeedingSegment(breast: b, start: now),
    ];
    s.journal.update(current, {
      'segments': [for (final g in segs) g.toMap()],
    });
  }

  void _pause(FeedingSession current) {
    final s = SessionScope.of(context);
    final now = s.clock();
    s.journal.update(current, {
      'segments': [
        for (final g in current.segments)
          (g.end == null
                  ? FeedingSegment(breast: g.breast, start: g.start, end: now)
                  : g)
              .toMap(),
      ],
    });
  }

  void _finish(FeedingSession current) {
    final s = SessionScope.of(context);
    final now = s.clock();
    s.journal.update(current, {
      'endedAt': now,
      'segments': [
        for (final g in current.segments)
          (g.end == null
                  ? FeedingSegment(breast: g.breast, start: g.start, end: now)
                  : g)
              .toMap(),
      ],
    });
    Haptics.done(context);
    Navigator.pop(context);
  }

  static String _mmss(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  Widget _breastFeeding(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<JournalEntry>>(
      stream: s.journal.watchItems(),
      builder: (context, snap) {
        final now = s.clock();
        final current = (snap.data ?? const <JournalEntry>[])
            .whereType<FeedingSession>()
            .where((e) => e.childId == widget.childId && e.endedAt == null)
            .firstOrNull;
        final active = current?.segments
            .where((g) => g.end == null)
            .firstOrNull;
        Widget side(Breast b, String label) {
          final on = active?.breast == b;
          final total = current?.breastAt(b, now) ?? Duration.zero;
          return Expanded(
            child: SizedBox(
              height: 124,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: on ? KColors.accent : KColors.card,
                  foregroundColor: on ? Colors.white : KColors.ink,
                  side: BorderSide(color: KColors.accent, width: 2),
                ),
                // Toucher le sein en cours met en pause.
                onPressed: on
                    ? () => _pause(current!)
                    : () => _startBreast(b, current),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(label),
                    const SizedBox(height: 4),
                    Text(
                      _mmss(total),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (on)
                      const Text('en cours', style: TextStyle(fontSize: 12)),
                    if (on)
                      const Text(
                        'toucher = pause',
                        style: TextStyle(fontSize: 11),
                      ),
                  ],
                ),
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              current == null
                  ? 'Touchez le sein pour lancer le chrono'
                  : 'Tétée · ${_mmss(current.totalAt(now))}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: CoachTarget(
                    id: 'breast-left',
                    child: Row(children: [side(Breast.left, 'Sein gauche')]),
                  ),
                ),
                const SizedBox(width: 12),
                side(Breast.right, 'Sein droit'),
              ],
            ),
            if (current != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: active == null ? null : () => _pause(current),
                      icon: const Icon(Icons.pause),
                      label: const Text('Pause'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CoachTarget(
                      id: 'meal-done',
                      child: FilledButton.icon(
                        onPressed: () => _finish(current),
                        icon: const Icon(Icons.check),
                        label: const Text('Terminer'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Le chrono continue si vous fermez l’appli, et l’autre '
                'parent le voit.',
                textAlign: TextAlign.center,
                style: TextStyle(color: KColors.muted, fontSize: 12),
              ),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CoachTarget(
              id: 'meal-type',
              child: SegmentedButton<_Meal>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: _Meal.tetee, label: Text('Tétée')),
                  ButtonSegment(value: _Meal.biberon, label: Text('Biberon')),
                  ButtonSegment(value: _Meal.repas, label: Text('Vrai repas')),
                ],
                selected: {_type},
                onSelectionChanged: (v) => setState(() => _type = v.first),
              ),
            ),
            const SizedBox(height: 14),
            if (_type == _Meal.tetee)
              _breastFeeding(context)
            else ...[
              if (_type == _Meal.biberon) ...[
                Text(
                  '$_ml ml bus',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Slider(
                  value: _ml.toDouble(),
                  min: 10,
                  max: 300,
                  divisions: 29,
                  label: '$_ml ml',
                  onChanged: (v) => setState(() => _ml = v.round()),
                ),
              ] else ...[
                TextField(
                  controller: _food,
                  decoration: const InputDecoration(
                    labelText: 'Ce qu’il a mangé',
                    hintText: 'Purée carottes, compote…',
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final a in ['Tout', 'La moitié', 'Un peu', 'Refusé'])
                      ChoiceChip(
                        label: Text(a),
                        selected: _amount == a,
                        onSelected: (_) => setState(() => _amount = a),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                height: 52,
                child: CoachTarget(
                  id: 'meal-done',
                  child: FilledButton(
                    onPressed: _save,
                    child: const Text('Noter'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DiaperSheet extends StatefulWidget {
  const _DiaperSheet();
  @override
  State<_DiaperSheet> createState() => _DiaperSheetState();
}

class _DiaperSheetState extends State<_DiaperSheet> {
  bool _pee = true;
  bool _stool = false;
  StoolAspect _aspect = StoolAspect.normal;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            alignment: WrapAlignment.center,
            children: [
              FilterChip(
                label: const Text('Pipi'),
                selected: _pee,
                onSelected: (v) => setState(() => _pee = v),
              ),
              FilterChip(
                label: const Text('Selles'),
                selected: _stool,
                onSelected: (v) => setState(() => _stool = v),
              ),
            ],
          ),
          if (_stool) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (final (a, l) in [
                  (StoolAspect.normal, 'Normales'),
                  (StoolAspect.liquide, 'Liquides'),
                  (StoolAspect.dur, 'Dures'),
                  (StoolAspect.glaireux, 'Glaireuses'),
                  (StoolAspect.sang, 'Avec du sang'),
                ])
                  ChoiceChip(
                    label: Text(l),
                    selected: _aspect == a,
                    onSelected: (_) => setState(() => _aspect = a),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _pee || _stool
                  ? () {
                      Haptics.success(context);
                      Navigator.pop(context, (
                        _pee,
                        _stool,
                        _stool ? _aspect : null,
                      ));
                    }
                  : null,
              child: const Text('Noter'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Raccourcis du widget d'écran d'accueil : repas, dodo/réveil, change.
Future<void> journalShortcut(
  BuildContext context,
  String childId,
  String action,
) async {
  final card = JournalCard(childId: childId);
  switch (action) {
    case 'meal':
      await card._meal(context);
    case 'diaper':
      await card._diaper(context);
    case 'sleep':
      final s = SessionScope.of(context);
      final all = await s.journal.watchItems().first;
      if (!context.mounted) return;
      final sleeping = all
          .whereType<SleepSession>()
          .where((e) => e.childId == childId && e.endedAt == null)
          .firstOrNull;
      card._sleep(context, sleeping);
      Haptics.success(context);
      ScaffoldMessenger.of(context).showSnackBar(
        KokoSnackBar(
          content: Text(sleeping == null ? 'Dodo noté 😴' : 'Réveil noté 🌞'),
        ),
      );
  }
}
