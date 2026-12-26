import 'dart:async';

import '../coach/coach.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/models/evidence.dart';
import '../agenda/agenda_logic.dart';
import '../ai/consultation_ai.dart';
import '../ai/prescription_ai.dart';
import '../evidence/evidence_service.dart';
import '../evidence/evidence_viewer.dart';

import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/pediatric.dart';
import '../agenda/pediatric_builder.dart';
import 'answer_sheet.dart';
import 'early_rdv.dart';
import 'consultation_screen.dart';
import 'measure_sheet.dart';
import '../../app/haptics.dart';
import '../../app/koko_snack.dart';

/// Ouvre le compte-rendu d'un RDV (à compléter ou déjà validé).
Future<void> openReport(BuildContext context, String appointmentId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReportScreen(appointmentId: appointmentId),
      ),
    );

/// Dernière valeur connue d'une mesure, prise dans les autres comptes-rendus.
double? previousMeasure(
  List<ConsultationReport> all,
  ConsultationReport current,
  String field,
) {
  final others =
      all
          .where(
            (r) =>
                r.childId == current.childId &&
                r.id != current.id &&
                r.toFields()[field] != null,
          )
          .toList()
        ..sort(
          (a, b) => (b.endedAt ?? b.meta.createdAt).compareTo(
            a.endedAt ?? a.meta.createdAt,
          ),
        );
  return others.isEmpty ? null : others.first.toFields()[field] as double?;
}

/// Compte-rendu : se remplit au cabinet ou plus tard (mesures à la roue,
/// réponses aux questions, consignes). Tout est enregistré au fil de l'eau ;
/// « Valider » clôt le RDV.
class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.appointmentId});
  final String appointmentId;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<ConsultationReport>>(
      stream: s.consultations.watchItems(),
      builder: (context, snap) {
        final all = snap.data;
        final r = all?.where((x) => x.id == appointmentId).firstOrNull;
        if (all == null || r == null) {
          return KScaffold(
            appBar: AppBar(title: const Text('Compte-rendu')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return PediatricBuilder(
          builder: (context, o, _) {
            final a = o.byId(appointmentId);
            if (a == null) {
              return KScaffold(
                appBar: AppBar(),
                body: const Center(child: Text('Ce RDV n’existe plus.')),
              );
            }
            final asked = askedDuring(o, a);
            final missingAnswers = asked
                .where((q) => q.answer?.isNotEmpty != true)
                .length;
            final missingMeasures = measureSpecs
                .where((m) => r.toFields()[m.field] == null)
                .length;
            final todo = missingAnswers + missingMeasures;
            Future<void> finish() async {
              if (!r.validated) {
                if (PediatricOverview.isLaterDay(a, s.clock())) {
                  final choice = await askEarlyRdv(context, a);
                  if (choice == null || !context.mounted) return;
                  if (choice == EarlyRdv.trial) {
                    resetTrial(s, o, a, r);
                    final messenger = ScaffoldMessenger.of(context);
                    Haptics.done(context);
                    Navigator.of(context).popUntil((route) => route.isFirst);
                    messenger.showSnackBar(
                      KokoSnackBar(
                        content: Text(
                          'Essai terminé : le RDV du ${frDate(a.scheduledAt)} '
                          'reste à venir.',
                        ),
                      ),
                    );
                    return;
                  }
                  moveToActualDate(s, a, r);
                } else {
                  s.appointments.update(a, {
                    'status': AppointmentStatus.done.name,
                  });
                }
                s.consultations.update(r, {
                  'validated': true,
                  'endedAt': r.endedAt ?? s.clock(),
                });
                // L'accès de la nounou ou de mamie à ce RDV se ferme.
                s.family
                    .closeAppointmentForGuests(
                      familyId: s.familyId,
                      appointmentId: a.id,
                    )
                    .ignore();
              }
              final messenger = ScaffoldMessenger.of(context);
              Haptics.done(context);
              Navigator.of(context).popUntil((route) => route.isFirst);
              if (!r.validated) {
                messenger.showSnackBar(
                  KokoSnackBar(
                    content: Text('RDV terminé, compte-rendu validé ✅'),
                  ),
                );
              }
            }

            return KScaffold(
              sideAction: CoachTarget(
                id: 'report-done',
                child: SideButton(
                  r.validated ? 'Accueil' : 'Valider le RDV',
                  icon: r.validated ? Icons.home_outlined : Icons.verified,
                  color: KColors.accent,
                  onTap: finish,
                ),
              ),
              bottomNavigationBar: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: CoachTarget(
                    id: 'report-done',
                    child: SizedBox(
                      height: 54,
                      child: FilledButton.icon(
                        icon: Icon(
                          r.validated ? Icons.home_outlined : Icons.verified,
                        ),
                        label: Text(
                          r.validated
                              ? 'Retour à l’accueil'
                              : 'Valider et terminer le RDV',
                        ),
                        onPressed: finish,
                      ),
                    ),
                  ),
                ),
              ),
              appBar: AppBar(
                title: const Text('Compte-rendu'),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Chip(
                      label: Text(
                        r.validated
                            ? 'Validé'
                            : (todo == 0 ? 'Prêt à valider' : 'À compléter'),
                      ),
                      backgroundColor: r.validated || todo == 0
                          ? KColors.soft
                          : KColors.warm,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: r.validated || todo == 0
                            ? KColors.sageDark
                            : KColors.important,
                      ),
                      side: BorderSide.none,
                    ),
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
                            '${capitalize(frDay(a.scheduledAt))} · ${o.reasonOf(a)}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(o.whoOf(a)),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                r.consent == RecordingConsent.accepted
                                    ? Icons.graphic_eq
                                    : Icons.mic_off,
                                size: 18,
                                color: KColors.muted,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  r.consent == RecordingConsent.accepted
                                      ? 'Enregistrement de ${_duration(r.recordedSeconds)}, audio original gardé'
                                      : 'Consultation sans enregistrement',
                                  style: TextStyle(
                                    color: KColors.muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          _Recordings(appointment: a, overview: o, report: r),
                          if (r.inProgress) ...[
                            const SizedBox(height: 8),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: KColors.alert,
                              ),
                              onPressed: () => openConsultation(context, a.id),
                              icon: const Icon(Icons.mic),
                              label: const Text('Reprendre la consultation'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  // L'ordonnance d'abord, tout en haut : RDV prévu ou imprévu.
                  const SizedBox(height: 12),
                  _PrescriptionSection(appointment: a),
                  if (!r.validated && todo > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        'Rien n’est perdu : ce qui manque peut être ajouté maintenant ou plus tard (rappel sur l’accueil). Chaque ajout est daté et signé dans l’historique.',
                        style: TextStyle(
                          fontSize: 13,
                          color: KColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  const SectionLabel('Mesures'),
                  Card(
                    child: Column(
                      children: [
                        for (final m in measureSpecs)
                          _MeasureTile(spec: m, report: r, all: all),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionLabel('Réponses du médecin (${asked.length})'),
                  if (asked.isEmpty)
                    Text(
                      'Aucune question posée pendant ce RDV.',
                      style: TextStyle(color: KColors.muted),
                    ),
                  for (final q in asked)
                    Card(
                      child: ListTile(
                        onTap: () => showAnswerSheet(context, q, a),
                        title: Text(
                          q.text,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          q.answer?.isNotEmpty == true
                              ? q.answer!
                              : 'Réponse à compléter',
                          style: TextStyle(
                            color: q.answer?.isNotEmpty == true
                                ? KColors.ink
                                : KColors.important,
                            fontWeight: q.answer?.isNotEmpty == true
                                ? FontWeight.w400
                                : FontWeight.w700,
                          ),
                        ),
                        trailing: const Icon(Icons.edit_outlined),
                      ),
                    ),
                  const SizedBox(height: 14),
                  const SectionLabel('Conclusion et consignes'),
                  _AutoSaveField(
                    report: r,
                    field: 'conclusion',
                    label: 'Ce qu’a dit le médecin',
                  ),
                  const SizedBox(height: 10),
                  _AutoSaveField(
                    report: r,
                    field: 'instructions',
                    label: 'Consignes (traitement, examens, prochain RDV)',
                  ),
                  const SizedBox(height: 12),
                  if (!r.validated) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => Navigator.maybePop(context),
                      child: const Text('Compléter plus tard'),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  static String _duration(int seconds) {
    final m = seconds ~/ 60;
    if (m == 0) return '$seconds s';
    return '$m min';
  }
}

class _MeasureTile extends StatelessWidget {
  const _MeasureTile({
    required this.spec,
    required this.report,
    required this.all,
  });
  final MeasureSpec spec;
  final ConsultationReport report;
  final List<ConsultationReport> all;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final value = report.toFields()[spec.field] as double?;
    final prev = previousMeasure(all, report, spec.field);
    return ListTile(
      title: Text(
        spec.label,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: prev == null
          ? null
          : Text(
              value == null
                  ? 'Dernière : ${spec.format(prev)}'
                  : 'Écart : ${spec.formatDiff(value - prev)}',
            ),
      trailing: Text(
        value == null ? 'À compléter' : spec.format(value),
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: value == null ? KColors.important : KColors.ink,
        ),
      ),
      onTap: () async {
        final v = await showMeasureSheet(
          context,
          spec: spec,
          start: value ?? prev ?? spec.fallback,
          previous: prev,
        );
        if (v != null) {
          s.consultations.update(report, {
            spec.field: double.parse(v.toStringAsFixed(spec.decimals)),
          });
        }
      },
    );
  }
}

class _AutoSaveField extends StatefulWidget {
  const _AutoSaveField({
    required this.report,
    required this.field,
    required this.label,
  });
  final ConsultationReport report;
  final String field;
  final String label;

  @override
  State<_AutoSaveField> createState() => _AutoSaveFieldState();
}

class _AutoSaveFieldState extends State<_AutoSaveField> {
  late final _c = TextEditingController(
    text: widget.report.toFields()[widget.field] as String?,
  );
  Timer? _debounce;
  late ConsultationReport _latest = widget.report;
  AppSession? _session;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session = SessionScope.of(context);
  }

  @override
  void didUpdateWidget(_AutoSaveField old) {
    super.didUpdateWidget(old);
    _latest = widget.report;
  }

  void _save() {
    final text = _c.text.trim();
    _session?.consultations.update(_latest, {
      widget.field: text.isEmpty ? null : text,
    });
  }

  @override
  void dispose() {
    if (_debounce?.isActive == true) {
      _debounce!.cancel();
      _save();
    }
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _c,
    minLines: 2,
    maxLines: 6,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(
      labelText: widget.label,
      border: const OutlineInputBorder(),
      filled: true,
      fillColor: KColors.card,
    ),
    onChanged: (_) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 700), _save);
    },
  );
}

/// Enregistrements de la consultation : à réécouter pour compléter.
class _Recordings extends StatelessWidget {
  const _Recordings({
    required this.appointment,
    required this.overview,
    required this.report,
  });
  final Appointment appointment;
  final PediatricOverview overview;
  final ConsultationReport report;
  String get appointmentId => appointment.id;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<ClinicalEvidence>>(
      stream: s.evidence.watchItems(),
      builder: (context, snap) {
        final audio =
            (snap.data ?? const <ClinicalEvidence>[])
                .where(
                  (e) =>
                      e.appointmentId == appointmentId &&
                      e.type == EvidenceType.audio &&
                      (e.title ?? '').startsWith('Consultation'),
                )
                .toList()
              ..sort((a, b) => a.capturedAt.compareTo(b.capturedAt));
        if (audio.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 6,
            children: [
              for (final (i, _) in audio.indexed)
                ActionChip(
                  avatar: const Icon(Icons.play_arrow, size: 18),
                  label: Text(
                    audio.length == 1
                        ? 'Réécouter la consultation'
                        : 'Partie ${i + 1}',
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => EvidenceViewer(items: audio, index: i),
                    ),
                  ),
                ),
              if (s.ai != null)
                ActionChip(
                  avatar: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text('Résumer avec l’IA'),
                  onPressed: () => summarizeWithAi(
                    context,
                    recording: audio.last,
                    appointment: appointment,
                    overview: overview,
                    report: report,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Ordonnance du RDV : photo ou import, rangée dans le dossier, puis lue par
/// l'IA pour proposer les traitements.
class _PrescriptionSection extends StatelessWidget {
  const _PrescriptionSection({required this.appointment});
  final Appointment appointment;

  Future<void> _add(BuildContext context, {required bool camera}) async {
    final s = SessionScope.of(context);
    final r = await pickMedia(context, video: false, camera: camera);
    if (r == null || !context.mounted) return;
    final doc = await saveEvidence(
      s,
      childId: appointment.childId,
      type: EvidenceType.document,
      bytes: r.$1,
      ext: r.$2,
      mime: r.$3,
      source: camera ? EvidenceSource.inApp : EvidenceSource.imported,
      category: 'ordonnance',
      title: 'Ordonnance du ${frDayShort(appointment.scheduledAt)}',
      appointmentId: appointment.id,
    );
    if (doc == null || !context.mounted) return;
    await readPrescriptionWithAi(context, doc);
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<ClinicalEvidence>>(
      stream: s.evidence.watchItems(),
      builder: (context, snap) {
        final docs = (snap.data ?? const <ClinicalEvidence>[])
            .where(
              (e) =>
                  e.appointmentId == appointment.id &&
                  e.category == 'ordonnance',
            )
            .toList();
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.receipt_long_outlined, color: KColors.sageDark),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        docs.isEmpty
                            ? 'Une ordonnance ?'
                            : 'Ordonnance (${docs.length})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Photographiez-la : elle est rangée dans le dossier et '
                  'l’IA propose les traitements et les prises, à valider.',
                  style: TextStyle(color: KColors.muted, height: 1.35),
                ),
                for (final d in docs)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.description_outlined),
                    title: Text(d.title ?? 'Ordonnance'),
                    trailing: TextButton(
                      onPressed: () => readPrescriptionWithAi(context, d),
                      child: const Text('Lire avec l’IA'),
                    ),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: CoachTarget(
                        id: 'rx-photo',
                        child: FilledButton.icon(
                          onPressed: () => _add(context, camera: true),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Photographier'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _add(context, camera: false),
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Importer'),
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
}
