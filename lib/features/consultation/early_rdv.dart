import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/pediatric.dart';
import '../agenda/agenda_logic.dart';
import 'consultation_screen.dart';

/// Un RDV clos avant sa date : simple essai, ou consultation avancée ?
enum EarlyRdv { trial, happened }

/// Demande ce qui s'est passé avant de clore un RDV prévu un autre jour.
/// Null si le parent ferme sans choisir : rien ne change.
Future<EarlyRdv?> askEarlyRdv(BuildContext context, Appointment a) =>
    showDialog<EarlyRdv>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(Icons.event, color: KColors.accent, size: 32),
        title: Text('Ce RDV est prévu le ${frDate(a.scheduledAt)}'),
        content: const Text(
          'A-t-il déjà eu lieu ?\n\n'
          'Si c’était un essai, il reste dans vos RDV à venir, ses questions '
          'sont de nouveau à poser et les notes de l’essai sont effacées. '
          'Un enregistrement audio reste dans Dossier > Preuves.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, EarlyRdv.happened),
            child: const Text('Oui, il a eu lieu'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, EarlyRdv.trial),
            child: const Text('Non, c’était un essai'),
          ),
        ],
      ),
    );

/// Remet à venir un RDV ouvert ou validé pour essayer : compte-rendu vierge,
/// questions de nouveau à poser. Les anciennes valeurs restent dans
/// l'historique.
void resetTrial(
  AppSession s,
  PediatricOverview o,
  Appointment a,
  ConsultationReport? report,
) {
  s.appointments.update(a, {'status': AppointmentStatus.planned.name});
  if (report != null) {
    s.consultations.update(
      report,
      ConsultationReport(report.meta, childId: report.childId).toFields(),
    );
  }
  for (final q in askedDuring(o, a)) {
    s.questions.update(q, {
      'status': QuestionStatus.pending.name,
      'answer': null,
    });
  }
}

/// La consultation a été avancée : le RDV prend la date où elle a eu lieu.
void moveToActualDate(AppSession s, Appointment a, ConsultationReport? report) {
  s.appointments.update(a, {
    'status': AppointmentStatus.done.name,
    'scheduledAt': report?.startedAt ?? report?.endedAt ?? s.clock(),
  });
}
