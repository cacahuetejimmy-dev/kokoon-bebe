import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/appointment_screen.dart';
import '../dossier/dossier_screen.dart';
import '../family_data/family_data.dart';
import '../questions/add_question_sheet.dart';
import '../treatments/treatments_screen.dart';
import 'koko.dart';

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
      case KokoAction.none:
        break;
    }
  }
}
