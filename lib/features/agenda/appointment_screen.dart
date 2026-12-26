import 'package:material_ui/material_ui.dart';

import '../fiche/fiche_screen.dart';
import '../coach/coach.dart';
import '../koko/koko_spot.dart';
import '../../app/koko_snack.dart';
import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../core/models/family.dart';
import '../../core/models/pediatric.dart';
import '../consultation/consultation_screen.dart';
import '../questions/add_question_sheet.dart';
import '../questions/questions_screen.dart';
import '../journal/prep_summary_screen.dart';
import '../consultation/early_rdv.dart';
import 'agenda_logic.dart';
import 'pediatric_builder.dart';
import '../../app/haptics.dart';

/// Mémo automatique des RDV avec vaccin (expérience d'Elodie).
const vaccinePrep = [
  (
    'patch',
    'Poser les patchs anesthésiants',
    '45 min à 1 h avant le RDV, aux endroits indiqués par le médecin.',
  ),
  (
    'frigo',
    'Sortir les vaccins du frigo',
    'Ceux achetés en pharmacie, à emporter dans un sac isotherme.',
  ),
  (
    'carnet',
    'Prendre le carnet de santé',
    'Le médecin y note le vaccin et le numéro de lot.',
  ),
  (
    'doliprane',
    'Doliprane à la maison',
    'En cas de fièvre après le vaccin, selon la dose indiquée par le médecin.',
  ),
];

class AppointmentScreen extends StatelessWidget {
  const AppointmentScreen({super.key, required this.appointmentId});
  final String appointmentId;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return PediatricBuilder(
      builder: (context, o, _) {
        final a = o.byId(appointmentId);
        if (a == null) {
          return KScaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Ce RDV n’existe plus.')),
          );
        }
        final qs = o.openFor(a);
        final pro = o.practitionerOf(a);
        return KScaffold(
          appBar: AppBar(
            title: const Text('Fiche du RDV'),
            actions: [
              PopupMenuButton<String>(
                tooltip: 'Plus',
                onSelected: (v) => _delete(context, a, qs),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.delete_outline),
                      title: Text('Supprimer ce RDV'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${capitalize(frDayIn(a.scheduledAt, s.clock()))} · ${frTime(a.scheduledAt)}',
                        style: kTitle(23),
                      ),
                      const SizedBox(height: 2),
                      Text(o.whoOf(a), style: const TextStyle(fontSize: 15)),
                      Text(
                        [
                          if (pro?.address != null) pro!.address!,
                          o.reasonOf(a),
                        ].join(' · '),
                        style: TextStyle(fontSize: 13, color: KColors.muted),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        capitalize(relativeDay(a.scheduledAt, s.clock())),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: KColors.sageDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (PediatricOverview.closedEarly(a, s.clock())) ...[
                const SizedBox(height: 12),
                Card(
                  color: KColors.warm,
                  child: ListTile(
                    leading: Icon(Icons.event_repeat, color: KColors.important),
                    title: const Text(
                      'Ce RDV est marqué terminé avant sa date',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: const Text(
                      'Ses rappels sont coupés. Touchez ici pour corriger.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _fixEarly(context, o, a),
                  ),
                ),
              ],
              if (a.withVaccine) ...[
                const SizedBox(height: 12),
                KokoSpot(
                  topic: 'avant-rdv',
                  child: Material(
                    color: KColors.warm,
                    borderRadius: BorderRadius.circular(KColors.radius),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Avant de partir (${a.prepDone.length}/${vaccinePrep.length})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Text(
                            'RDV avec vaccin : ces rappels sont ajoutés tout seuls. Cochés ici, ils le sont pour les deux parents.',
                            style: TextStyle(fontSize: 13, height: 1.4),
                          ),
                          const SizedBox(height: 6),
                          for (final (key, title, sub) in vaccinePrep)
                            CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              value: a.prepDone.contains(key),
                              title: Text(
                                title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              subtitle: Text(sub),
                              onChanged: (v) => s.appointments.update(a, {
                                'prepDone': v == true
                                    ? [...a.prepDone, key]
                                    : a.prepDone
                                          .where((x) => x != key)
                                          .toList(),
                              }),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (a.status == AppointmentStatus.planned) ...[
                const SizedBox(height: 12),
                Card(
                  color: KColors.soft,
                  child: ListTile(
                    leading: Icon(Icons.insights, color: KColors.accent),
                    title: const Text(
                      'Synthèse depuis le dernier RDV',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: const Text(
                      'Repas, tétées, sommeil, couches, fièvre… résumés par '
                      'l’IA, avec des questions à ajouter',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openPrepSummary(context, a.id),
                  ),
                ),
                const SizedBox(height: 8),
                CoachTarget(
                  id: 'rdv-fiche',
                  child: Card(
                    color: KColors.soft,
                    child: ListTile(
                      leading: Icon(
                        Icons.picture_as_pdf_outlined,
                        color: KColors.accent,
                      ),
                      title: const Text(
                        'Fiche pour le médecin',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: const Text(
                        'Une page à montrer ou à partager en PDF : questions, '
                        'traitements, allergies, croissance',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        final kids = await s.children.watchItems().first;
                        final kid = kids
                            .where((k) => k.id == a.childId)
                            .firstOrNull;
                        if (kid == null || !context.mounted) return;
                        openFiche(context, kid, appointmentId: a.id);
                      },
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SectionLabel('Questions à poser (${qs.length})'),
                  ),
                  TextButton.icon(
                    onPressed: () => showQuestionSheet(
                      context,
                      overview: o,
                      childId: a.childId,
                      targetAppointmentId: a.id,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text(
                      'Ajouter',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              if (qs.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Pas encore de question pour ce RDV.',
                    style: TextStyle(color: KColors.muted),
                  ),
                ),
              for (final q in qs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: QuestionTile(question: q, overview: o),
                ),
              if (!a.scheduledAt.isBefore(s.clock())) _Escort(appointment: a),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: o.isToday(a) ? KColors.alert : KColors.muted,
                ),
                icon: const Icon(Icons.mic),
                label: Text(
                  a.scheduledAt.isBefore(s.clock())
                      ? 'Compte-rendu'
                      : 'Démarrer la consultation',
                ),
                onPressed: () => openConsultation(context, a.id),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Corrige un RDV validé avant sa date : essai, ou consultation avancée.
Future<void> _fixEarly(
  BuildContext context,
  PediatricOverview o,
  Appointment a,
) async {
  final s = SessionScope.of(context);
  final choice = await askEarlyRdv(context, a);
  if (choice == null) return;
  final report = (await s.consultations.watchItems().first)
      .where((r) => r.id == a.id)
      .firstOrNull;
  switch (choice) {
    case EarlyRdv.trial:
      resetTrial(s, o, a, report);
    case EarlyRdv.happened:
      moveToActualDate(s, a, report);
  }
  if (!context.mounted) return;
  Haptics.success(context);
  ScaffoldMessenger.of(context).showSnackBar(
    KokoSnackBar(
      content: Text(
        choice == EarlyRdv.trial
            ? 'C’est corrigé : ce RDV est de nouveau à venir, avec ses rappels.'
            : 'C’est corrigé : ce RDV est rangé à la date où il a eu lieu.',
      ),
    ),
  );
}

/// « Qui accompagne ? » : confier le RDV à la nounou ou à mamie. Elle voit
/// alors ce RDV et ses questions (jamais le reste du dossier) jusqu'au
/// lendemain, ou jusqu'à la validation du compte-rendu.
/// Supprime un RDV saisi par erreur, en double ou inutile.
/// Les questions rattachées repassent sur « Prochain pédiatre ».
/// Récupérable : « Annuler » juste après, ou la corbeille de l'app.
Future<void> _delete(
  BuildContext context,
  Appointment a,
  List<PediatricQuestion> qs,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      icon: Icon(Icons.delete_outline, color: KColors.alert, size: 32),
      title: Text(
        'Supprimer le RDV du ${frDayShort(a.scheduledAt)} à ${frTime(a.scheduledAt)} ?',
      ),
      content: Text(
        qs.isEmpty
            ? 'Il disparaît de l’agenda et des rappels.'
            : 'Il disparaît de l’agenda. ${qs.length} question${qs.length > 1 ? 's' : ''} rattachée${qs.length > 1 ? 's' : ''} repasse${qs.length > 1 ? 'nt' : ''} sur « Prochain pédiatre ».',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Non, garder'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: KColors.alert),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Oui, supprimer'),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  Haptics.warn(context);
  final s = SessionScope.of(context);
  final moved = [
    for (final q in qs)
      if (q.appointmentId == a.id) q,
  ];
  for (final q in moved) {
    s.questions.update(q, {'appointmentId': null});
  }
  s.appointments.softDelete(a);
  Navigator.of(context).pop();
}

class _Escort extends StatelessWidget {
  const _Escort({required this.appointment});
  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final a = appointment;
    return StreamBuilder<List<Member>>(
      stream: s.family.watchMembers(s.familyId),
      builder: (context, snap) {
        final guests = (snap.data ?? const <Member>[])
            .where(
              (m) =>
                  m.kind == MemberKind.guest &&
                  (m.scope?.childIds.contains(a.childId) ?? false),
            )
            .toList();
        final now = s.clock();
        final escort = guests
            .where((g) => g.scope!.canOpenAppointment(a.id, now))
            .firstOrNull;
        final until = DateTime(
          a.scheduledAt.year,
          a.scheduledAt.month,
          a.scheduledAt.day + 2,
        );
        return Card(
          margin: const EdgeInsets.only(top: 8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Qui accompagne ?',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('Un parent'),
                      selected: escort == null,
                      onSelected: (_) {
                        for (final g in guests) {
                          if (g.scope!.appointmentAccess.containsKey(a.id)) {
                            s.family.revokeAppointment(
                              familyId: s.familyId,
                              guest: g,
                              appointmentId: a.id,
                            );
                          }
                        }
                      },
                    ),
                    for (final g in guests)
                      ChoiceChip(
                        label: Text(g.label),
                        selected: escort?.uid == g.uid,
                        onSelected: (_) => s.family.grantAppointment(
                          familyId: s.familyId,
                          guest: g,
                          appointmentId: a.id,
                          until: until,
                        ),
                      ),
                  ],
                ),
                if (guests.isEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Invitez la nounou ou mamie depuis Famille pour lui confier un RDV.',
                      style: TextStyle(color: KColors.muted, fontSize: 13),
                    ),
                  )
                else if (escort != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${escort.label} voit ce RDV et ses questions, pas le reste du dossier. Accès fermé à la validation du compte-rendu.',
                      style: TextStyle(color: KColors.muted, fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
