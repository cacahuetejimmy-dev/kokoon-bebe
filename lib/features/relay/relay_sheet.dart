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
import '../moment/day_marks.dart';
import '../moment/moment_view.dart' show accentGradient;
import 'relay.dart';

Future<void> openRelay(BuildContext context, Relay relay) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: KColors.cream,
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
          child: _Bilan(r),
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

/// Les chiffres d'abord, puis les mots.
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
