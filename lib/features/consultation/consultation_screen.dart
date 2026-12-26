import 'dart:async';

import '../coach/coach.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/media/sound_recorder.dart';
import '../../core/models/evidence.dart';
import '../evidence/evidence_service.dart';

import '../../app/landscape.dart';
import '../../app/session.dart';
import '../../app/stethoscope_icon.dart';
import '../../app/theme.dart';
import '../../core/models/pediatric.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/pediatric_builder.dart';
import '../questions/add_question_sheet.dart';
import 'answer_sheet.dart';
import 'report_screen.dart';

/// Ouvre le mode consultation d'un RDV.
Future<void> openConsultation(BuildContext context, String appointmentId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => ConsultationScreen(appointmentId: appointmentId),
      ),
    );

/// Mode consultation, en deux temps comme le souhaite Elodie :
///  1. demander l'accord du médecin pour enregistrer ;
///  2. les questions, posées une à une, avec la réponse notée si on a le temps.
class ConsultationScreen extends StatelessWidget {
  const ConsultationScreen({super.key, required this.appointmentId});
  final String appointmentId;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<ConsultationReport>>(
      stream: s.consultations.watchItems(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const KScaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final report = snap.data!
            .where((r) => r.id == appointmentId)
            .firstOrNull;
        return PediatricBuilder(
          builder: (context, o, _) {
            final a = o.byId(appointmentId);
            if (a == null) {
              return KScaffold(
                appBar: AppBar(),
                body: const Center(child: Text('Ce RDV n’existe plus.')),
              );
            }
            if (report != null && report.endedAt != null) {
              return ReportScreen(appointmentId: appointmentId);
            }
            if (report == null || report.consent == RecordingConsent.notAsked) {
              return _ConsentStep(appointment: a, overview: o, report: report);
            }
            return _QuestionsStep(appointment: a, overview: o, report: report);
          },
        );
      },
    );
  }
}

class _ConsentStep extends StatelessWidget {
  const _ConsentStep({
    required this.appointment,
    required this.overview,
    required this.report,
  });
  final Appointment appointment;
  final PediatricOverview overview;
  final ConsultationReport? report;

  void _choose(BuildContext context, RecordingConsent consent) {
    final s = SessionScope.of(context);
    final now = s.clock();
    if (report == null) {
      s.consultations.create(
        ConsultationReport(
          s.consultations.newMeta(id: appointment.id),
          childId: appointment.childId,
          consent: consent,
          startedAt: now,
        ),
      );
    } else {
      s.consultations.update(report!, {
        'consent': consent.name,
        'startedAt': report!.startedAt ?? now,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return KScaffold(
      backgroundColor: KColors.hero,
      appBar: AppBar(
        backgroundColor: KColors.hero,
        foregroundColor: Colors.white,
        title: const Text(
          'En consultation',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
      sideAction: Column(
        spacing: 10,
        children: [
          CoachTarget(
            id: 'consent-yes',
            child: SideButton(
              'Oui, on enregistre',
              icon: Icons.mic,
              color: KColors.alert,
              onTap: () => _choose(context, RecordingConsent.accepted),
            ),
          ),
          SideButton(
            'Non, sans audio',
            icon: Icons.mic_off,
            onTap: () => _choose(context, RecordingConsent.refused),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'ÉTAPE 1 SUR 2 · ACCORD',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                overview.whoOf(appointment),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              const Text(
                'Demandez au médecin :',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(KColors.radius),
                ),
                child: const Text(
                  '« Est-ce que je peux enregistrer la consultation, pour ne rien oublier de vos conseils ? »',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'L’audio reste dans le dossier, chiffré, visible seulement par la famille.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              if (!Land.of(context)) ...[
                CoachTarget(
                  id: 'consent-yes',
                  child: SizedBox(
                    height: 64,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: KColors.alert,
                        textStyle: TextStyle(
                          fontFamily: DefaultTextStyle.of(context)
                              .style
                              .fontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      icon: const Icon(Icons.mic),
                      label: const Text('Oui, on enregistre'),
                      onPressed: () =>
                          _choose(context, RecordingConsent.accepted),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 56,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      textStyle: TextStyle(
                        fontFamily: DefaultTextStyle.of(context)
                            .style
                            .fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onPressed: () => _choose(context, RecordingConsent.refused),
                    child: const Text('Non, sans enregistrement'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _QuestionsStep extends StatefulWidget {
  const _QuestionsStep({
    required this.appointment,
    required this.overview,
    required this.report,
  });
  final Appointment appointment;
  final PediatricOverview overview;
  final ConsultationReport report;

  @override
  State<_QuestionsStep> createState() => _QuestionsStepState();
}

enum _Mic { starting, on, denied, unavailable, saved }

class _QuestionsStepState extends State<_QuestionsStep> {
  Timer? _tick;
  SoundRecorder? _rec;
  _Mic _mic = _Mic.starting;
  AppSession? _session;
  final _clip = Stopwatch();

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    if (widget.report.consent == RecordingConsent.accepted) _startMic();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session = SessionScope.of(context);
  }

  Future<void> _startMic() async {
    final r = SoundRecorder();
    try {
      // 16 kbit/s : environ 2 Mo pour 15 minutes, partagé avec l'autre parent.
      final ok = await r.start(bitRate: 16000);
      if (!mounted) return;
      if (!ok) {
        setState(() => _mic = _Mic.denied);
        return;
      }
      _rec = r;
      _clip.start();
      setState(() => _mic = _Mic.on);
    } catch (_) {
      if (mounted) setState(() => _mic = _Mic.unavailable);
    }
  }

  /// Arrête le micro et range l'audio original dans les preuves du RDV.
  Future<void> _saveAudio() async {
    final r = _rec;
    final s = _session;
    if (r == null || s == null) return;
    _rec = null;
    _clip.stop();
    try {
      final bytes = await r.stop();
      if (bytes != null && bytes.isNotEmpty) {
        await saveEvidence(
          s,
          childId: widget.appointment.childId,
          type: EvidenceType.audio,
          bytes: bytes,
          ext: r.ext,
          mime: r.mime,
          title:
              'Consultation du ${frDayShort(widget.appointment.scheduledAt)}',
          appointmentId: widget.appointment.id,
          durationSeconds: _clip.elapsed.inMilliseconds / 1000,
        );
      }
    } finally {
      await r.dispose();
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    // Quitter l'écran ne perd jamais l'enregistrement.
    _saveAudio().ignore();
    super.dispose();
  }

  Duration _elapsed(DateTime now) {
    final start = widget.report.startedAt ?? now;
    final d = now.difference(start);
    return d.isNegative ? Duration.zero : d;
  }

  Future<void> _finish() async {
    final s = SessionScope.of(context);
    final now = s.clock();
    final seconds = _mic == _Mic.on ? _clip.elapsed.inSeconds : 0;
    // L'audio se range en arrière-plan : on passe tout de suite au résumé.
    _saveAudio().ignore();
    s.consultations.update(widget.report, {
      'endedAt': now,
      'recordedSeconds': seconds,
    });
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ReportScreen(appointmentId: widget.appointment.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final o = widget.overview;
    final a = widget.appointment;
    final recording =
        widget.report.consent == RecordingConsent.accepted &&
        (_mic == _Mic.on || _mic == _Mic.starting);
    final start = widget.report.startedAt;
    // Questions glissées en direct par l'autre parent : en tête de liste.
    bool live(PediatricQuestion q) =>
        start != null &&
        q.meta.createdAt.isAfter(start) &&
        q.meta.createdBy != s.me.uid;
    final open = [...o.openFor(a)]
      ..sort((x, y) => (live(y) ? 1 : 0) - (live(x) ? 1 : 0));
    final asked = askedDuring(o, a);
    final e = _elapsed(s.clock());
    final mm = e.inMinutes.toString().padLeft(2, '0');
    final ss = (e.inSeconds % 60).toString().padLeft(2, '0');

    return KScaffold(
      appBar: AppBar(
        backgroundColor: KColors.hero,
        foregroundColor: Colors.white,
        title: const Text(
          'En consultation',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                Icon(
                  recording ? Icons.fiber_manual_record : Icons.mic_off,
                  color: recording ? const Color(0xFFFF6B5E) : Colors.white70,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  recording ? 'Enregistrement $mm:$ss' : 'Sans enregistrement',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    o.whoOf(a),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      sideAction: CoachTarget(
        id: 'consult-finish',
        child: SideButton(
          'Terminer',
          icon: Icons.stop_circle_outlined,
          color: KColors.alert,
          onTap: _finish,
        ),
      ),
      side: [
        Row(
          children: [
            Icon(
              recording ? Icons.fiber_manual_record : Icons.mic_off,
              color: recording ? const Color(0xFFFF6B5E) : Colors.white70,
              size: 18,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                recording ? '$mm:$ss' : 'Sans enregistrement',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: recording ? 24 : 14,
                ),
              ),
            ),
          ],
        ),
        Text(o.whoOf(a), style: const TextStyle(color: Colors.white70)),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          Text(
            'ÉTAPE 2 SUR 2 · QUESTIONS',
            style: TextStyle(
              color: KColors.muted,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              fontSize: 12,
            ),
          ),
          if (widget.report.consent == RecordingConsent.accepted) ...[
            const SizedBox(height: 8),
            _Note(switch (_mic) {
              _Mic.starting => 'Démarrage du micro…',
              _Mic.on => 'Le micro enregistre, même sans réseau. Gardez l’écran allumé ; l’original sera rangé dans les preuves du RDV.',
              _Mic.denied => 'Micro refusé : autorisez-le dans les réglages du téléphone. La consultation continue sans enregistrement.',
              _Mic.unavailable || _Mic.saved => 'Micro indisponible ici. La consultation continue sans enregistrement.',
            }),
          ],
          const SizedBox(height: 12),
          SectionLabel('À poser (${open.length})'),
          if (open.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Toutes les questions ont été posées.',
                style: TextStyle(color: KColors.muted),
              ),
            ),
          ...Land.columns(context, [
            for (final q in open)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: live(q)
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '⚡ En direct, envoyée pendant la consultation',
                            style: TextStyle(
                              color: KColors.important,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          _AskCard(question: q, appointment: a),
                        ],
                      )
                    : _AskCard(question: q, appointment: a),
              ),
          ]),
          if (asked.isNotEmpty) ...[
            const SizedBox(height: 10),
            SectionLabel('Posées (${asked.length})'),
            for (final q in asked)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _AskCard(question: q, appointment: a),
              ),
          ],
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () => showQuestionSheet(
              context,
              overview: o,
              childId: a.childId,
              targetAppointmentId: a.id,
            ),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter une question'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: CoachTarget(
            id: 'consult-finish',
            child: SizedBox(
              height: 56,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: KColors.hero,
                  textStyle: TextStyle(
                    fontFamily: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.fontFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('Terminer la consultation'),
                onPressed: _finish,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Questions déjà posées pendant ce RDV.
List<PediatricQuestion> askedDuring(PediatricOverview o, Appointment a) => o
    .questions
    .where((q) => q.status == QuestionStatus.asked && q.appointmentId == a.id)
    .toList();

class _AskCard extends StatelessWidget {
  const _AskCard({required this.question, required this.appointment});
  final PediatricQuestion question;
  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final q = question;
    final done = q.status == QuestionStatus.asked;
    return Material(
      color: done ? KColors.soft : KColors.card,
      borderRadius: BorderRadius.circular(KColors.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(KColors.radius),
        onTap: () => showAnswerSheet(context, q, appointment),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                color: done ? KColors.sageDark : KColors.muted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (q.important && !done)
                      Text(
                        'IMPORTANT',
                        style: TextStyle(
                          color: KColors.important,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    Text(
                      q.text,
                      style: TextStyle(
                        fontSize: done ? 15 : 17,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    if (done) ...[
                      const SizedBox(height: 4),
                      Text(
                        q.answer?.isNotEmpty == true
                            ? q.answer!
                            : 'Réponse à compléter après le RDV',
                        style: TextStyle(
                          fontSize: 14,
                          color: q.answer?.isNotEmpty == true
                              ? KColors.ink
                              : KColors.important,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: KColors.warm,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(text, style: const TextStyle(fontSize: 12.5, height: 1.35)),
  );
}

/// Bouton central « Consulter » : ouvre directement la consultation du jour
/// (ou celle en cours). Sans RDV aujourd'hui, propose les prochains.
Future<void> startConsultationFromShortcut(BuildContext context) async {
  final s = SessionScope.of(context);
  final childId = s.selectedChildId.value;
  final now = s.clock();
  final appts = (await s.appointments.watchItems().first)
      .where((a) => childId == null || a.childId == childId)
      .toList();
  final reports = await s.consultations.watchItems().first;
  final kids = await s.children.watchItems().first;
  if (!context.mounted) return;

  final running = reports
      .where((r) => r.inProgress && (childId == null || r.childId == childId))
      .firstOrNull;
  if (running != null) return openConsultation(context, running.id);

  bool sameDay(DateTime d) =>
      d.year == now.year && d.month == now.month && d.day == now.day;
  final today =
      appts
          .where(
            (a) =>
                a.status == AppointmentStatus.planned && sameDay(a.scheduledAt),
          )
          .toList()
        ..sort(
          (x, y) => x.scheduledAt
              .difference(now)
              .abs()
              .compareTo(y.scheduledAt.difference(now).abs()),
        );
  if (today.isNotEmpty) return openConsultation(context, today.first.id);

  final upcoming =
      appts
          .where(
            (a) =>
                a.status == AppointmentStatus.planned &&
                a.scheduledAt.isAfter(now),
          )
          .toList()
        ..sort((x, y) => x.scheduledAt.compareTo(y.scheduledAt));
  final name =
      kids.where((k) => k.id == childId).firstOrNull?.firstName ?? 'l’enfant';
  final pros = {
    for (final p in await s.practitioners.watchItems().first) p.id: p,
  };
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: KColors.cream,
    builder: (sheet) => SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Pas de RDV aujourd’hui pour $name',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Le jour J, ce bouton ouvre directement la consultation. Un RDV imprévu ? Démarrez-le ici, avec l’enregistrement et le compte-rendu IA.',
              style: TextStyle(color: KColors.muted, height: 1.4),
            ),
            const SizedBox(height: 12),
            _UnplannedCard(
              childId: childId ?? kids.firstOrNull?.id,
              practitioners: pros.values.toList(),
              onStarted: (id) {
                Navigator.pop(sheet);
                openConsultation(context, id);
              },
            ),
            const SizedBox(height: 14),
            const SectionLabel('Ou un RDV prévu'),
            const SizedBox(height: 6),
            if (upcoming.isEmpty) const Text('Aucun RDV à venir.'),
            for (final a in upcoming.take(3))
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(
                    '${capitalize(frDay(a.scheduledAt))} · ${frTime(a.scheduledAt)}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    [
                      a.whoLabel(pros[a.practitionerId]),
                      if (a.reasonDetail != null) a.reasonDetail!,
                    ].join(' · '),
                  ),
                  trailing: StethoscopeIcon(color: KColors.alert),
                  onTap: () {
                    Navigator.pop(sheet);
                    openConsultation(context, a.id);
                  },
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// RDV imprévu (médecin de garde, urgences…) : crée le RDV maintenant et ouvre
/// la consultation (accord, enregistrement, compte-rendu IA) comme d'habitude.
class _UnplannedCard extends StatefulWidget {
  const _UnplannedCard({
    required this.childId,
    required this.practitioners,
    required this.onStarted,
  });
  final String? childId;
  final List<Practitioner> practitioners;
  final void Function(String appointmentId) onStarted;
  @override
  State<_UnplannedCard> createState() => _UnplannedCardState();
}

class _UnplannedCardState extends State<_UnplannedCard> {
  static const _where = ['Pédiatre', 'Médecin de garde', 'Urgences', 'Autre'];
  String? _proId;
  String _kind = 'Pédiatre';
  final _why = TextEditingController();

  @override
  void initState() {
    super.initState();
    _proId = widget.practitioners
        .where((p) => p.kind == PractitionerKind.pediatre)
        .firstOrNull
        ?.id;
  }

  @override
  void dispose() {
    _why.dispose();
    super.dispose();
  }

  void _start() {
    final childId = widget.childId;
    if (childId == null) return;
    final s = SessionScope.of(context);
    final why = _why.text.trim();
    final a = Appointment(
      s.appointments.newMeta(),
      childId: childId,
      scheduledAt: s.clock(),
      practitionerId: _kind == 'Pédiatre' ? _proId : null,
      reason: AppointmentReason.symptome,
      reasonDetail: [
        'RDV imprévu',
        if (_kind != 'Pédiatre') _kind,
        if (why.isNotEmpty) why,
      ].join(' · '),
    );
    s.appointments.create(a);
    widget.onStarted(a.id);
  }

  @override
  Widget build(BuildContext context) {
    final pediatres = widget.practitioners
        .where((p) => p.kind == PractitionerKind.pediatre)
        .toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KColors.alertSoft,
        borderRadius: BorderRadius.circular(KColors.radius),
        border: Border.all(color: KColors.alert.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.flash_on, color: KColors.alert),
              const SizedBox(width: 6),
              Text(
                'RDV imprévu',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: KColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in _where)
                ChoiceChip(
                  label: Text(k),
                  selected: _kind == k,
                  onSelected: (_) => setState(() => _kind = k),
                ),
            ],
          ),
          if (_kind == 'Pédiatre' && pediatres.length > 1) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in pediatres)
                  ChoiceChip(
                    label: Text(p.name),
                    selected: _proId == p.id,
                    onSelected: (_) => setState(() => _proId = p.id),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: _why,
            decoration: const InputDecoration(
              labelText: 'Motif (facultatif)',
              hintText: 'Fièvre, chute, toux…',
            ),
          ),
          const SizedBox(height: 10),
          CoachTarget(
            id: 'consult-now',
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: KColors.alert,
                foregroundColor: KColors.dark ? KColors.cream : Colors.white,
              ),
              onPressed: widget.childId == null ? null : _start,
              icon: const Icon(Icons.mic),
              label: const Text('Démarrer maintenant'),
            ),
          ),
        ],
      ),
    );
  }
}
