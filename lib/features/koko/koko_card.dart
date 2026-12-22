import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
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
import 'koko.dart';
import 'koko_chat.dart';

/// L'assistant sur l'accueil : un seul conseil à la fois, avec son action.
class KokoCard extends StatelessWidget {
  const KokoCard({super.key, required this.child, required this.overview});
  final Child child;
  final PediatricOverview overview;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final p = s.prefs;
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        if (!p.kokoOnHome) return const SizedBox.shrink();
        return FamilyDataBuilder(
          builder: (context, data) {
            final tip = kokoTip(
              child: child,
              o: overview,
              data: data,
              tone: p.kokoTone,
              name: p.kokoName,
              dismissed: p.dismissed,
            );
            if (tip == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                color: tip.celebration ? KColors.soft : KColors.warm,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primary,
                            child: Text(
                              p.kokoName.characters.first.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.kokoName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(tip.text),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (tip.progress != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: tip.progress,
                            minHeight: 8,
                          ),
                        ),
                      ],
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 4,
                        children: [
                          if (s.ai != null)
                            TextButton.icon(
                              onPressed: () => openKokoChat(
                                context,
                                familyContext: _context(data),
                              ),
                              icon: const Icon(
                                Icons.chat_bubble_outline,
                                size: 18,
                              ),
                              label: const Text('Demander'),
                            ),
                          if (tip.id != 'calm')
                            TextButton(
                              onPressed: () => p.dismiss(tip.id),
                              child: Text(
                                tip.celebration ? 'Merci' : 'Plus tard',
                              ),
                            ),
                          if (tip.cta != null)
                            FilledButton.tonal(
                              onPressed: () => _act(context, tip),
                              child: Text(tip.cta!),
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
      'Enfant : ${child.firstName}, ${child.ageLabel(now)}.',
      if (child.allergies.isNotEmpty)
        'Allergies : ${child.allergies.join(', ')}.',
      if (meds.isNotEmpty)
        'Traitements en cours : ${meds.map((t) => '${t.medication} (${t.dose})').join(', ')}.',
      if (next != null)
        'Prochain RDV : ${frDay(next.scheduledAt)}, ${o.reasonOf(next)}, questions prévues : ${o.openFor(next).map((q) => q.text).join(' ; ')}.',
      'Garde aujourd’hui : ${data.careDay(child.id, now).keeper.label}.',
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
