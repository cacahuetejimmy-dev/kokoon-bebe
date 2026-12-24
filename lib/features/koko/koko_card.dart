import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../core/models/treatment.dart';
import '../../core/models/child.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/agenda_screen.dart';
import '../agenda/appointment_screen.dart';
import '../dossier/dossier_screen.dart';
import '../family_data/family_data.dart';
import '../questions/add_question_sheet.dart';
import '../treatments/treatments_screen.dart';
import '../questions/frequent_questions.dart' show ageInMonths;
import 'age_tips.dart';
import 'confetti.dart';
import 'koko.dart';
import 'koko_avatar.dart';
import 'koko_chat.dart';

/// L'assistant sur l'accueil, comme sur la maquette : la mascotte Koko,
/// un conseil à la fois avec son action, « Conseil suivant » et un compteur.
class KokoCard extends StatefulWidget {
  const KokoCard({super.key, required this.child, required this.overview});
  final Child child;
  final PediatricOverview overview;

  @override
  State<KokoCard> createState() => _KokoCardState();
}

class _KokoCardState extends State<KokoCard>
    with AutomaticKeepAliveClientMixin {
  /// Gardée en mémoire au défilement : sinon elle se recrée vide puis
  /// regrandit, et l'accueil saute quand on remonte.
  @override
  bool get wantKeepAlive => true;

  int _index = 0;
  String? _celebrated;

  Child get child => widget.child;
  PediatricOverview get overview => widget.overview;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = SessionScope.of(context);
    final p = s.prefs;
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        if (!p.kokoOnHome) return const SizedBox.shrink();
        return FamilyDataBuilder(
          builder: (context, data) {
            final tips = kokoTips(
              child: child,
              o: overview,
              data: data,
              tone: p.kokoTone,
              name: p.kokoName,
              dismissed: p.dismissed,
            );
            final tip = tips[_index % tips.length];
            final party = tip.celebration && _celebrated != tip.id;
            if (party) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() => _celebrated = tip.id);
              });
            }
            Widget card(KokoTip tip, int i) => Container(
              key: ValueKey(tip.id),
              decoration: KStyle.current.isNew
                  ? switch (KStyle.current) {
                      KStyle.carnet => BoxDecoration(color: KColors.cream),
                      KStyle.mosaique => BoxDecoration(
                        color: KStyle.current.tint(tip.celebration ? 2 : 1),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      _ => BoxDecoration(
                        color: KColors.card,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: KColors.accent.withValues(alpha: 0.14),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                    }
                  : BoxDecoration(
                      color: tip.celebration ? KColors.soft : KColors.warm,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: scheme.primary.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
              padding: KStyle.current == KStyle.carnet
                  ? const EdgeInsets.only(bottom: 4)
                  : (KStyle.current.isNew
                        ? const EdgeInsets.fromLTRB(16, 16, 12, 8)
                        : const EdgeInsets.fromLTRB(12, 12, 8, 6)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      KokoAvatar(
                        size: KStyle.current.isNew ? 66 : 52,
                        happy: tip.celebration,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${p.kokoName}, votre assistant',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ),
                                if (tips.length > 1 && KStyle.current.isNew)
                                  Semantics(
                                    button: true,
                                    label: 'Conseil suivant',
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () => setState(() => _index++),
                                      child: Padding(
                                        padding: const EdgeInsets.all(6),
                                        child: Row(
                                          children: [
                                            Text(
                                              '${i + 1} sur ${tips.length}',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: KColors.ink,
                                              ),
                                            ),
                                            Icon(
                                              Icons.chevron_right,
                                              size: 20,
                                              color: KColors.ink,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
                                else if (tips.length > 1)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: KColors.card,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${i + 1}/${tips.length}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tip.text,
                              maxLines: KStyle.current.isNew ? 3 : null,
                              overflow: KStyle.current.isNew
                                  ? TextOverflow.ellipsis
                                  : null,
                              style: KStyle.current == KStyle.carnet
                                  ? KStyle.current
                                        .title(20)
                                        .copyWith(
                                          height: 1.25,
                                          letterSpacing: -0.2,
                                        )
                                  : const TextStyle(fontSize: 15, height: 1.35),
                            ),
                            // Trois lignes au plus : la carte reste compacte, le
                            // conseil entier s'ouvre d'un toucher.
                            if (KStyle.current.isNew && tip.text.length > 105)
                              InkWell(
                                onTap: () => showModalBottomSheet<void>(
                                  context: context,
                                  showDragHandle: true,
                                  backgroundColor: KColors.cream,
                                  builder: (_) => SafeArea(
                                    child: SingleChildScrollView(
                                      padding: const EdgeInsets.fromLTRB(
                                        24,
                                        0,
                                        24,
                                        28,
                                      ),
                                      child: Text(
                                        tip.text,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          height: 1.45,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    'Lire la suite',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: KColors.sageDark,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (tip.progress != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: tip.progress),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, _) =>
                            LinearProgressIndicator(value: v, minHeight: 8),
                      ),
                    ),
                  ],
                  if (KStyle.current.isNew) ...[
                    const Spacer(),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (tip.cta != null) ...[
                          FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 46),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                              textStyle: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            onPressed: () => _act(context, tip),
                            child: Text(tip.cta!),
                          ),
                          const SizedBox(width: 4),
                        ],
                        if (s.ai != null)
                          TextButton(
                            onPressed: () => openKokoChat(
                              context,
                              familyContext: _context(data),
                              ageDays: data.now
                                  .difference(child.birthDate)
                                  .inDays,
                            ),
                            child: const Text('Demander'),
                          ),
                        if (tip.id != 'calm')
                          Flexible(
                            child: TextButton(
                              onPressed: () => p.dismiss(tip.id),
                              child: Text(
                                tip.celebration ? 'Merci' : 'Plus tard',
                                maxLines: 1,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ] else
                    const SizedBox(height: 4),
                  if (!KStyle.current.isNew)
                    Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 2,
                      children: [
                        if (tips.length > 1)
                          TextButton(
                            onPressed: () => setState(() => _index++),
                            child: const Text('Conseil suivant'),
                          ),
                        if (tip.id != 'calm')
                          TextButton(
                            onPressed: () => p.dismiss(tip.id),
                            child: Text(
                              tip.celebration ? 'Merci' : 'Plus tard',
                            ),
                          ),
                        if (s.ai != null)
                          TextButton.icon(
                            onPressed: () => openKokoChat(
                              context,
                              familyContext: _context(data),
                              ageDays: data.now
                                  .difference(child.birthDate)
                                  .inDays,
                            ),
                            icon: const Icon(
                              Icons.chat_bubble_outline,
                              size: 18,
                            ),
                            label: const Text('Demander'),
                          ),
                        if (tip.cta != null)
                          FilledButton(
                            onPressed: () => _act(context, tip),
                            child: Text(tip.cta!),
                          ),
                      ],
                    ),
                ],
              ),
            );

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Tous les conseils sont posés l'un sur l'autre : la carte
                  // garde la taille du plus long, rien ne bouge en dessous.
                  IntrinsicHeight(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        for (final (i, t) in tips.indexed)
                          IgnorePointer(
                            ignoring: t.id != tip.id,
                            child: AnimatedOpacity(
                              opacity: t.id == tip.id ? 1 : 0,
                              duration: const Duration(milliseconds: 260),
                              child: ExcludeSemantics(
                                excluding: t.id != tip.id,
                                child: card(t, i),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (party && !MediaQuery.of(context).disableAnimations)
                    const Positioned.fill(
                      child: IgnorePointer(child: Confetti()),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Ce que l'assistant sait de l'enfant (sans nom de famille ni adresse).
  String _context(FamilyData data) {
    final now = data.now;
    final o = overview;
    final next = o.next;
    final meds = data.activeTreatments(child.id, now);
    return [
      'Aujourd’hui : ${frDay(now)}.',
      'Enfant : ${child.firstName}, ${child.ageLabel(now)}.',
      if (child.allergies.isNotEmpty)
        'Allergies : ${child.allergies.join(', ')}.',
      if (meds.isNotEmpty)
        'Traitements en cours : ${meds.map((t) => '${t.medication} (${t.dose})').join(', ')}.',
      if (next != null)
        'Prochain RDV : ${frDay(next.scheduledAt)}, ${o.reasonOf(next)}, questions prévues : ${o.openFor(next).map((q) => q.text).join(' ; ')}.',
      'Garde aujourd’hui : ${data.careDay(child.id, now).keeper.label}, demain : ${data.careDay(child.id, now.add(const Duration(days: 1))).keeper.label}.',
      'Repères officiels pour son âge :',
      for (final t in ageTipTexts(
        ageInMonths(child.birthDate, now),
        now.difference(child.birthDate).inDays,
      ))
        '- ${t.replaceAll('\n', ' ')}',
    ].join('\n');
  }

  void _act(BuildContext context, KokoTip tip) {
    final nav = Navigator.of(context);
    switch (tip.action) {
      case KokoAction.addQuestion:
        showQuestionSheet(context, overview: overview, childId: child.id);
      case KokoAction.openAppointment:
        final a = overview.next;
        if (a != null) {
          nav.push(
            MaterialPageRoute<void>(
              builder: (_) => AppointmentScreen(appointmentId: a.id),
            ),
          );
        }
      case KokoAction.openTreatments:
        openTreatments(context);
      case KokoAction.openDossier:
        nav.push(
          MaterialPageRoute<void>(builder: (_) => const DossierScreen()),
        );
      case KokoAction.openAgenda:
        nav.push(MaterialPageRoute<void>(builder: (_) => const AgendaScreen()));
      case KokoAction.none:
        break;
    }
  }
}
