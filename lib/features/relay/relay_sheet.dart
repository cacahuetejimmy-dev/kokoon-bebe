import 'package:material_ui/material_ui.dart';

import '../../app/haptics.dart';
import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../core/models/relay.dart';
import '../../core/models/transmission.dart';
import '../coach/coach.dart';
import '../journal/journal_card.dart';
import '../koko/koko_avatar.dart';
import '../moment/day_marks.dart';
import '../moment/moment_view.dart' show accentGradient;
import 'relay.dart';

/// Présentation comparée dans la démo, le temps du choix d'Elodie.
enum RelayLook { bilan, koko, carnet }

RelayLook relayLook = RelayLook.bilan;

Future<void> openRelay(BuildContext context, Relay relay) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: relayLook == RelayLook.carnet && !KColors.dark
          ? const Color(0xFFFFFBEE)
          : KColors.cream,
      builder: (_) => RelaySheet(relay),
    );

class RelaySheet extends StatelessWidget {
  const RelaySheet(this.r, {super.key});
  final Relay r;

  void _received(BuildContext context) {
    final s = SessionScope.of(context);
    Haptics.success(context);
    if (r.receipt == null) {
      s.relays.create(
        RelayReceipt(
          s.relays.newMeta(id: r.id),
          childId: r.childId,
          byName: s.me.label,
          at: s.clock(),
        ),
      );
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: switch (relayLook) {
            RelayLook.bilan => _Bilan(r),
            RelayLook.koko => _KokoTells(r),
            RelayLook.carnet => _Notebook(r),
          },
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, Land.of(context) ? 8 : 20),
        child: CoachTarget(
          id: 'relay-ok',
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: () => _received(context),
            icon: const Icon(Icons.check),
            label: Text(
              r.receipt == null ? 'Bien reçu' : 'Fermer',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ),
    ],
  );
}

String _title(Relay r) => 'La journée de ${r.childName}';
String _place(Relay r) =>
    '${keeperPlace(r.care.keeper)}, depuis ${frTime(r.since)}';

String _doses(Relay r) => [
  for (final d in r.given)
    '${d.treatment.medication} donné à ${frTime(d.given!.givenAt)} par ${d.given!.givenByName}',
].join('\n');

String _waiting(Relay r) => [
  for (final d in r.waiting)
    '${d.treatment.medication} de ${d.plan.time} : pas coché, à demander',
].join('\n');

/// Version A : les chiffres d'abord, puis les mots.
class _Bilan extends StatelessWidget {
  const _Bilan(this.r);
  final Relay r;

  @override
  Widget build(BuildContext context) {
    Widget tile(MarkRow row, String value) {
      final last = r.last(row);
      return Expanded(
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
          decoration: BoxDecoration(
            color: KColors.card,
            borderRadius: BorderRadius.circular(KColors.radius),
            boxShadow: KColors.shadow,
          ),
          child: Column(
            children: [
              KBadge(row.glyph, size: 48),
              const SizedBox(height: 8),
              FittedBox(child: Text(value, style: kTitle(21))),
              Text(
                row.label,
                style: TextStyle(fontSize: 13.5, color: KColors.muted),
              ),
              const SizedBox(height: 4),
              Text(
                last == null
                    ? '–'
                    : '${last.note ? 'noté' : 'dernier'} ${frTime(last.end ?? last.start)}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: KColors.ink,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_title(r), style: kTitle(26)),
        const SizedBox(height: 4),
        Text(
          capitalize(_place(r)),
          style: TextStyle(fontSize: 15, color: KColors.muted),
        ),
        const SizedBox(height: 16),
        Row(
          spacing: 10,
          children: [
            tile(MarkRow.repas, '${r.count(MarkRow.repas)}'),
            tile(
              MarkRow.dodo,
              r.sleepTotal == null
                  ? '${r.count(MarkRow.dodo)}'
                  : JournalCard.ago(r.sleepTotal!),
            ),
            tile(MarkRow.change, '${r.count(MarkRow.change)}'),
          ],
        ),
        if (r.given.isNotEmpty || r.waiting.isNotEmpty) ...[
          const SizedBox(height: 14),
          _Box(
            glyph: KGlyph.pill,
            title: 'Traitements',
            text: [
              _doses(r),
              _waiting(r),
            ].where((t) => t.isNotEmpty).join('\n'),
            alert: r.waiting.isNotEmpty,
          ),
        ],
        for (final w in r.words) ...[
          const SizedBox(height: 10),
          _Box(
            glyph: w.kind.glyph,
            title:
                '${w.byName} · ${w.kind.label} · ${frTime(w.meta.createdAt)}',
            text: w.text,
            alert: w.important,
          ),
        ],
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.glyph,
    required this.title,
    required this.text,
    this.alert = false,
  });
  final KGlyph glyph;
  final String title, text;
  final bool alert;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: alert ? KColors.alertSoft : KColors.card,
      borderRadius: BorderRadius.circular(KColors.radius * 0.8),
      boxShadow: KColors.shadow,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        KBadge(glyph, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 13, color: KColors.muted)),
              Text(
                text,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: KColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Version B : Koko raconte, en bulles, comme pour la dictée.
class _KokoTells extends StatelessWidget {
  const _KokoTells(this.r);
  final Relay r;

  String get _facts {
    final n = r.name;
    String when(MarkRow row) {
      final m = r.last(row);
      return m == null
          ? ''
          : ' (${m.note ? 'le dernier noté' : 'le dernier'} à ${frTime(m.end ?? m.start)})';
    }

    final meals = r.count(MarkRow.repas), changes = r.count(MarkRow.change);
    final naps = r.count(MarkRow.dodo);
    return [
          if (meals > 0) '$meals repas${when(MarkRow.repas)}',
          if (naps > 0)
            '${r.sleepTotal == null ? plural(naps, 'dodo') : '${JournalCard.ago(r.sleepTotal!)} de dodo'}${when(MarkRow.dodo)}',
          if (changes > 0)
            '${plural(changes, 'change')}${when(MarkRow.change)}',
        ]
        .map((l) => '• $l')
        .join('\n')
        .ifEmpty('Pas de repas ni de dodo noté pour $n.');
  }

  @override
  Widget build(BuildContext context) {
    final bubbles = <Widget>[
      _Bubble(
        '${r.name} était ${_place(r)}. Voici ce qui a été noté :\n$_facts',
      ),
      if (r.given.isNotEmpty || r.waiting.isNotEmpty)
        _Bubble(
          [_doses(r), _waiting(r)].where((t) => t.isNotEmpty).join('\n'),
          alert: r.waiting.isNotEmpty,
        ),
      for (final w in r.words)
        _Bubble(w.text, from: '${w.byName} · ${frTime(w.meta.createdAt)}'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const KokoAvatar(size: 58),
            const SizedBox(width: 12),
            Expanded(child: Text(_title(r), style: kTitle(23))),
          ],
        ),
        const SizedBox(height: 12),
        for (final (i, b) in bubbles.indexed) _Appear(delay: i * 450, child: b),
      ],
    );
  }
}

/// Les bulles arrivent l'une après l'autre.
class _Appear extends StatelessWidget {
  const _Appear({required this.delay, required this.child});
  final int delay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final on = SessionScope.of(context).prefs.animations;
    if (!on) return child;
    final total = 350 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOut),
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: c),
      ),
      child: child,
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.text, {this.from, this.alert = false});
  final String text;

  /// Mot recopié de la nounou ou de Mamie, à droite.
  final String? from;
  final bool alert;

  @override
  Widget build(BuildContext context) => Align(
    alignment: from == null ? Alignment.centerLeft : Alignment.centerRight,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 330),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 11, 16, 12),
      decoration: BoxDecoration(
        color: alert
            ? KColors.alertSoft
            : from == null
            ? KColors.card
            : KColors.soft,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(from == null ? 6 : 22),
          topRight: Radius.circular(from == null ? 22 : 6),
          bottomLeft: const Radius.circular(22),
          bottomRight: const Radius.circular(22),
        ),
        boxShadow: from == null ? KColors.shadow : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (from case final f?)
            Text(
              f,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: KColors.sageDark,
              ),
            ),
          Text(
            text,
            style: TextStyle(fontSize: 16, height: 1.45, color: KColors.ink),
          ),
        ],
      ),
    ),
  );
}

/// Version C : la page du carnet de liaison, écrite heure par heure.
class _Notebook extends StatelessWidget {
  const _Notebook(this.r);
  final Relay r;

  @override
  Widget build(BuildContext context) {
    final ink = KColors.dark ? KColors.ink : const Color(0xFF27406B);
    TextStyle hand(double size) => TextStyle(
      fontFamily: 'Caveat',
      fontSize: size,
      height: 1.15,
      fontWeight: FontWeight.w700,
      color: ink,
    );
    final lines = <(DateTime, KGlyph, String)>[
      for (final m in r.marks)
        if (!m.note)
          (
            m.start,
            m.row.glyph,
            m.end == null ? m.label : '${m.label} (jusqu’à ${frTime(m.end!)})',
          ),
      for (final w in r.words)
        (w.meta.createdAt, w.kind.glyph, '${w.byName} : ${w.text}'),
      for (final d in r.given)
        (
          d.given!.givenAt,
          KGlyph.pill,
          '${d.treatment.medication}, donné par ${d.given!.givenByName}',
        ),
      for (final d in r.waiting)
        (
          d.due,
          KGlyph.pill,
          '${d.treatment.medication} : pas coché, à demander',
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_title(r), textAlign: TextAlign.center, style: hand(38)),
        Text(
          '${capitalize(frDay(r.day))}, ${keeperPlace(r.care.keeper)}',
          textAlign: TextAlign.center,
          style: hand(22),
        ),
        const SizedBox(height: 10),
        for (final (at, g, text) in lines)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: KColors.dark ? KColors.line : const Color(0xFFCFE0F0),
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  SizedBox(width: 58, child: Text(frTime(at), style: hand(21))),
                  Container(
                    width: 2,
                    height: 34,
                    color: const Color(0xFFE79A9A),
                  ),
                  const SizedBox(width: 10),
                  KBadge(g, size: 32),
                  const SizedBox(width: 10),
                  Expanded(child: Text(text, style: hand(23))),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Sur l'accueil, tant que personne n'a dit « Bien reçu ».
class RelayCard extends StatelessWidget {
  const RelayCard(this.r, {super.key});
  final Relay r;

  @override
  Widget build(BuildContext context) => CoachTarget(
    id: 'home-relay',
    child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: accentGradient(),
        borderRadius: BorderRadius.circular(KColors.radius),
        boxShadow: KColors.shadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(14, 6, 12, 6),
          onTap: () => openRelay(context, r),
          leading: const KBadge(KGlyph.chat, size: 44),
          title: Text(_title(r), style: kTitle(18, color: Colors.white)),
          subtitle: const Text(
            'Le résumé pour qui récupère',
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
          trailing: const Icon(Icons.chevron_right, color: Colors.white),
        ),
      ),
    ),
  );
}

extension on Relay {
  String get name => childName;
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}
