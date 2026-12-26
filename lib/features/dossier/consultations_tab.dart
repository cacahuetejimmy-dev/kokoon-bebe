import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../../core/models/pediatric.dart';
import '../agenda/pediatric_builder.dart';
import '../consultation/report_screen.dart';

/// Toutes les consultations passées d'un enfant, avec conclusion et
/// consignes, de la plus récente à la plus ancienne.
class ConsultationsTab extends StatelessWidget {
  const ConsultationsTab({super.key, required this.child});
  final Child child;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return PediatricBuilder(
      builder: (context, o, _) => StreamBuilder<List<ConsultationReport>>(
        stream: s.consultations.watchItems(),
        builder: (context, snap) {
          final reports = {
            for (final r in snap.data ?? const <ConsultationReport>[]) r.id: r,
          };
          final past =
              [...o.past, ...o.upcoming]
                  .where(
                    (a) =>
                        a.childId == child.id &&
                        (a.status == AppointmentStatus.done ||
                            reports[a.id]?.startedAt != null),
                  )
                  .toList()
                ..sort((x, y) => y.scheduledAt.compareTo(x.scheduledAt));
          if (past.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Les comptes-rendus des consultations de ${child.firstName} '
                  'apparaîtront ici, du plus récent au plus ancien.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: KColors.muted),
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              Text(
                '${past.length} consultation${past.length > 1 ? 's' : ''}',
                style: TextStyle(color: KColors.muted),
              ),
              const SizedBox(height: 8),
              for (final a in past)
                _ConsultationCard(
                  appointment: a,
                  report: reports[a.id],
                  who: o.whoOf(a),
                  reason: o.reasonOf(a),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ConsultationCard extends StatelessWidget {
  const _ConsultationCard({
    required this.appointment,
    required this.report,
    required this.who,
    required this.reason,
  });
  final Appointment appointment;
  final ConsultationReport? report;
  final String who;
  final String reason;

  @override
  Widget build(BuildContext context) {
    final r = report;
    String n(double v) => v
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '')
        .replaceAll('.', ',');
    final measures = [
      if (r?.weightKg != null) '${n(r!.weightKg!)} kg',
      if (r?.heightCm != null) '${n(r!.heightCm!)} cm',
      if (r?.headCm != null) 'PC ${n(r!.headCm!)} cm',
    ];
    Widget line(IconData icon, String label, String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: KColors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label : ',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: text),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(KColors.radius),
        onTap: () => openReport(context, appointment.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${capitalize(frDay(appointment.scheduledAt))} · $who',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  if (r?.validated == true)
                    const Icon(
                      Icons.check_circle,
                      color: Color(0xFF2E9E5B),
                      size: 20,
                    ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              Text(reason, style: TextStyle(color: KColors.muted)),
              if (measures.isNotEmpty)
                line(Icons.straighten, 'Mesures', measures.join(' · ')),
              if ((r?.conclusion ?? '').trim().isNotEmpty)
                line(Icons.summarize_outlined, 'Conclusion', r!.conclusion!),
              if ((r?.instructions ?? '').trim().isNotEmpty)
                line(Icons.checklist, 'Consignes', r!.instructions!),
              if (r == null ||
                  ((r.conclusion ?? '').trim().isEmpty &&
                      (r.instructions ?? '').trim().isEmpty))
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Compte-rendu à compléter',
                    style: TextStyle(
                      color: KColors.important,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
