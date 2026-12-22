import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/journal.dart';
import '../consultation/measure_sheet.dart';

/// Journal du jour sur l'accueil : 4 gros boutons et un résumé replié.
class JournalCard extends StatelessWidget {
  const JournalCard({super.key, required this.childId});
  final String childId;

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
        final meals = today
            .where((e) => e is BottleFeed || e is FeedingSession)
            .length;
        final changes = today.whereType<DiaperChange>().length;
        var sleep = Duration.zero;
        for (final e in mine.whereType<SleepSession>()) {
          final a = e.startedAt.isBefore(start) ? start : e.startedAt;
          final b = e.endedAt ?? now;
          if (b.isAfter(a)) sleep += b.difference(a);
        }
        final lastMeal = mine
            .where((e) => e is BottleFeed || e is FeedingSession)
            .firstOrNull;
        final summary = [
          '$meals repas',
          '${sleep.inHours} h ${(sleep.inMinutes % 60).toString().padLeft(2, '0')} de sommeil',
          '$changes change${changes > 1 ? 's' : ''}',
          if (lastMeal != null)
            'dernier repas il y a ${_ago(now.difference(lastMeal.startedAt))}',
        ].join(' · ');

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                  child: Row(
                    children: [
                      _Big('🍼', 'Repas', () => _meal(context)),
                      _Big(
                        sleeping == null ? '😴' : '🌞',
                        sleeping == null
                            ? 'Dodo'
                            : 'Réveil (${_ago(now.difference(sleeping.startedAt))})',
                        () => _sleep(context, sleeping),
                        highlight: sleeping != null,
                      ),
                      _Big('🧷', 'Change', () => _diaper(context)),
                      _Big('🌡️', 'Temp.', () => _temp(context)),
                    ],
                  ),
                ),
                ExpansionTile(
                  shape: const Border(),
                  title: const Text(
                    'Journal du jour',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(summary),
                  children: [
                    if (today.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Rien de noté aujourd’hui.',
                          style: TextStyle(color: KColors.muted),
                        ),
                      ),
                    for (final e in today)
                      ListTile(
                        dense: true,
                        leading: Text(
                          _emoji(e),
                          style: const TextStyle(fontSize: 20),
                        ),
                        title: Text(_label(e, now)),
                        subtitle: Text(frTime(e.startedAt)),
                        trailing: IconButton(
                          tooltip: 'Supprimer',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            s.journal.softDelete(e);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Supprimé.'),
                                action: SnackBarAction(
                                  label: 'Annuler',
                                  onPressed: () => s.journal.restore(e),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _ago(Duration d) => d.inMinutes < 60
      ? '${d.inMinutes} min'
      : '${d.inHours} h ${(d.inMinutes % 60).toString().padLeft(2, '0')}';

  static String _emoji(JournalEntry e) => switch (e) {
    BottleFeed() || FeedingSession() => '🍼',
    SleepSession() => '😴',
    DiaperChange() => '🧷',
    TemperatureReading() => '🌡️',
    MedicationDose() => '💊',
    JournalNote() => '📝',
  };

  static String _label(JournalEntry e, DateTime now) =>
      switch (e) {
        BottleFeed(:final drunkMl) =>
          'Biberon${drunkMl == null ? '' : ' · $drunkMl ml'}',
        FeedingSession(:final segments) =>
          'Tétée${segments.isEmpty ? '' : ' · ${segments.map((g) => '${g.breast == Breast.left ? 'G' : 'D'} ${g.durationAt(now).inMinutes} min').join(', ')}'}',
        SleepSession(:final endedAt, :final startedAt) =>
          endedAt == null
              ? 'Dort depuis ${_ago(now.difference(startedAt))}'
              : 'Sommeil · ${_ago(endedAt.difference(startedAt))}',
        DiaperChange(:final pee, :final stool, :final stoolAspect) => [
          if (pee) 'Pipi',
          if (stool)
            'Selles${stoolAspect == null || stoolAspect == StoolAspect.normal ? '' : ' (${stoolAspect.name})'}',
        ].join(' + ').ifEmpty('Change'),
        TemperatureReading(:final celsius) =>
          '${celsius.toStringAsFixed(1).replaceAll('.', ',')} °C',
        MedicationDose(:final name, :final dose) => '$name · $dose',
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

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

class _Big extends StatelessWidget {
  const _Big(this.emoji, this.label, this.onTap, {this.highlight = false});
  final String emoji;
  final String label;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: highlight ? KColors.warm : KColors.sand,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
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

class _MealSheetState extends State<_MealSheet> {
  bool _bottle = true;
  int _ml = 120;
  Breast _breast = Breast.left;
  int _minutes = 10;

  void _save() {
    final s = SessionScope.of(context);
    final now = s.clock();
    if (_bottle) {
      s.journal.create(
        BottleFeed(
          s.journal.newMeta(),
          childId: widget.childId,
          startedAt: now,
          drunkMl: _ml,
        ),
      );
    } else {
      final start = now.subtract(Duration(minutes: _minutes));
      s.journal.create(
        FeedingSession(
          s.journal.newMeta(),
          childId: widget.childId,
          startedAt: start,
          endedAt: now,
          segments: [FeedingSegment(breast: _breast, start: start, end: now)],
        ),
      );
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('Biberon')),
                ButtonSegment(value: false, label: Text('Tétée')),
              ],
              selected: {_bottle},
              onSelectionChanged: (v) => setState(() => _bottle = v.first),
            ),
            const SizedBox(height: 14),
            if (_bottle) ...[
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
              Wrap(
                spacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  for (final (b, l) in [
                    (Breast.left, 'Sein gauche'),
                    (Breast.right, 'Sein droit'),
                  ])
                    ChoiceChip(
                      label: Text(l),
                      selected: _breast == b,
                      onSelected: (_) => setState(() => _breast = b),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  for (final m in [5, 10, 15, 20, 30])
                    ChoiceChip(
                      label: Text('$m min'),
                      selected: _minutes == m,
                      onSelected: (_) => setState(() => _minutes = m),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              height: 52,
              child: FilledButton(onPressed: _save, child: const Text('Noter')),
            ),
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
                  ? () => Navigator.pop(context, (
                      _pee,
                      _stool,
                      _stool ? _aspect : null,
                    ))
                  : null,
              child: const Text('Noter'),
            ),
          ),
        ],
      ),
    ),
  );
}
