import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/haptics.dart';
import '../../app/session.dart';
import '../../app/stethoscope_icon.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../core/models/family.dart';
import '../../core/models/journal.dart';
import '../../core/models/pediatric.dart';
import '../../core/models/transmission.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/appointment_screen.dart';
import '../consultation/consultation_screen.dart';
import '../coach/coach.dart';
import '../family_data/family_data.dart';
import '../koko/koko_spot.dart';
import '../treatments/treatments_screen.dart';
import 'day_marks.dart';
import 'day_view.dart';
import 'moment.dart';

/// Tout ce que l'accueil sait du moment présent.
class MomentData {
  const MomentData({
    required this.moment,
    required this.lines,
    required this.now,
    required this.overview,
    required this.data,
    required this.childId,
    required this.entries,
    required this.transmissions,
    this.rdv,
  });
  final HomeMoment moment;
  final List<MomentLine> lines;
  final DateTime now;
  final PediatricOverview overview;
  final FamilyData data;
  final String childId;
  final List<JournalEntry> entries;
  final List<Transmission> transmissions;
  final Appointment? rdv;
}

/// Reconstruit l'accueil quand les données changent, et chaque minute.
class MomentBuilder extends StatefulWidget {
  const MomentBuilder({
    super.key,
    required this.childId,
    required this.overview,
    required this.builder,
  });
  final String childId;
  final PediatricOverview overview;
  final Widget Function(BuildContext context, MomentData? m) builder;

  @override
  State<MomentBuilder> createState() => _MomentBuilderState();
}

class _MomentBuilderState extends State<MomentBuilder> {
  late final Timer _tick;
  AppSession? _session;
  final _subs = <StreamSubscription<Object?>>[];
  List<JournalEntry>? _entries;
  List<Transmission> _notes = const [];
  List<Member> _people = const [];

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = SessionScope.of(context);
    if (identical(s, _session)) return;
    _session = s;
    _stop();
    _subs
      ..add(s.journal.watchItems().listen((v) => setState(() => _entries = v)))
      ..add(
        s.transmissions.watchItems().listen((v) => setState(() => _notes = v)),
      )
      ..add(
        s.family
            .watchMembers(s.familyId)
            .listen((v) => setState(() => _people = v)),
      );
  }

  void _stop() {
    for (final x in _subs) {
      x.cancel();
    }
    _subs.clear();
  }

  @override
  void dispose() {
    _tick.cancel();
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FamilyDataBuilder(
    builder: (context, data) {
      final entries = _entries;
      if (entries == null) return widget.builder(context, null);
      final o = widget.overview;
      final now = data.now;
      final rdv = todaysAppointment(o, now);
      final moment = homeMoment(now, rdv: rdv);
      return widget.builder(
        context,
        MomentData(
          moment: moment,
          now: now,
          overview: o,
          data: data,
          childId: widget.childId,
          entries: entries,
          transmissions: _notes,
          rdv: rdv,
          lines: momentLines(
            moment: moment,
            childId: widget.childId,
            data: data,
            overview: o,
            entries: entries,
            rdv: rdv,
            prep: vaccinePrep,
            escort: _people
                .where((p) => p.uid == rdv?.escortUid)
                .firstOrNull
                ?.label,
          ),
        ),
      );
    },
  );
}

/// Lignes du moment. [light] : sur fond coloré ou ciel de nuit.
class MomentLines extends StatelessWidget {
  const MomentLines(this.m, {super.key, this.light = false});
  final MomentData m;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final prep = m.lines.where((l) => l.prepKey != null).toList();
    final ink = light ? Colors.white : KColors.ink;
    final muted = light ? Colors.white.withValues(alpha: 0.82) : KColors.muted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (prep.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Column(
              children: [
                for (final l in prep)
                  _Check(line: l, ink: ink, onTap: () => _prep(context, l)),
              ],
            ),
          ),
        for (final l in m.lines)
          if (l.prepKey == null)
            KokoSpot(
              topic: l.topic ?? 'journal',
              child: _Line(line: l, ink: ink, muted: muted, light: light),
            ),
      ],
    );
  }

  void _prep(BuildContext context, MomentLine l) {
    final a = m.rdv!;
    if (l.checked != true) Haptics.success(context);
    SessionScope.of(context).appointments.update(a, {
      'prepDone': l.checked == true
          ? a.prepDone.where((x) => x != l.prepKey).toList()
          : [...a.prepDone, l.prepKey!],
    });
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.line, required this.ink, required this.onTap});
  final MomentLine line;
  final Color ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: line.checked,
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(
              line.checked == true
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked,
              color: ink,
              size: 24,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                line.title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line({
    required this.line,
    required this.ink,
    required this.muted,
    required this.light,
  });
  final MomentLine line;
  final Color ink, muted;
  final bool light;

  @override
  Widget build(BuildContext context) => line.toTreatments
      ? InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => openTreatments(context),
          child: _row(context),
        )
      : _row(context);

  Widget _row(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        if (line.glyph case final g?)
          KBadge(g, size: 40)
        else
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: light
                  ? Colors.white.withValues(alpha: 0.18)
                  : KColors.soft,
            ),
            child: Icon(
              line.icon,
              size: 23,
              color: light ? Colors.white : KColors.sageDark,
            ),
          ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                line.title,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              if (line.sub.isNotEmpty)
                Text(
                  line.sub,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: line.late && !light ? KColors.alert : muted,
                    fontWeight: line.late ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
            ],
          ),
        ),
        if (line.toTreatments) Icon(Icons.chevron_right, color: muted),
        if (line.dose case final d?)
          IconButton(
            tooltip: 'Marquer comme donné',
            iconSize: 32,
            icon: Icon(Icons.radio_button_unchecked, color: muted),
            onPressed: () {
              Haptics.success(context);
              markDose(context, d, given: true);
            },
          ),
      ],
    ),
  );
}

/// « Consulter » dans la carte du jour de RDV.
class ConsultNow extends StatelessWidget {
  const ConsultNow(this.rdv, {super.key});
  final Appointment rdv;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    style: FilledButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: const Color(0xFFA3261C),
      minimumSize: const Size.fromHeight(50),
    ),
    onPressed: () => openConsultation(context, rdv.id),
    icon: const StethoscopeIcon(size: 24, color: Color(0xFFA3261C)),
    label: const Text(
      'Consulter',
      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    ),
  );
}

String momentTitle(MomentData m) => m.rdv != null && m.moment == HomeMoment.rdv
    ? 'RDV ${countdown(m.rdv!.scheduledAt, m.now)}'
    : m.moment.title;

LinearGradient accentGradient() => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Color.lerp(KColors.accent, Colors.white, 0.10)!,
    Color.lerp(KColors.accent, Colors.black, 0.28)!,
  ],
);

const nightGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF2B2F63), Color(0xFF151A3A)],
);

/// Version A : la carte du moment, en tête de l'accueil.
class MomentCard extends StatelessWidget {
  const MomentCard(this.m, {super.key});
  final MomentData m;

  @override
  Widget build(BuildContext context) {
    if (m.lines.isEmpty) return const SizedBox.shrink();
    final rdv = m.moment == HomeMoment.rdv ? m.rdv : null;
    final night = m.moment == HomeMoment.nuit;
    final light = rdv != null || night;
    return CoachTarget(
      id: 'home-moment',
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: KColors.card,
          gradient: night
              ? nightGradient
              : rdv != null
              ? accentGradient()
              : null,
          borderRadius: BorderRadius.circular(KColors.radius),
          boxShadow: KColors.shadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
            child: MomentBody(m, light: light),
          ),
        ),
      ),
    );
  }
}

/// Version B : le moment, posé dans le ciel de l'en-tête.
class SkyMoment extends StatelessWidget {
  const SkyMoment(this.m, {super.key});
  final MomentData m;

  @override
  Widget build(BuildContext context) {
    final night = m.moment == HomeMoment.nuit;
    final rdv = m.moment == HomeMoment.rdv;
    return CoachTarget(
      id: 'home-moment',
      child: Container(
        margin: const EdgeInsets.only(right: 4),
        decoration: BoxDecoration(
          gradient: rdv ? accentGradient() : null,
          color: night
              ? Colors.white.withValues(alpha: 0.12)
              : KColors.card.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(KColors.radius),
          border: Border.all(
            color: Colors.white.withValues(alpha: night ? 0.25 : 0.7),
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 10),
            child: MomentBody(m, light: night || rdv),
          ),
        ),
      ),
    );
  }
}

/// Titre, RDV du jour s'il y en a un, puis les lignes utiles.
class MomentBody extends StatelessWidget {
  const MomentBody(this.m, {super.key, required this.light});
  final MomentData m;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final rdv = m.moment == HomeMoment.rdv ? m.rdv : null;
    final o = m.overview;
    final ink = light ? Colors.white : KColors.ink;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(momentTitle(m), style: kTitle(rdv == null ? 20 : 26, color: ink)),
        const SizedBox(height: 6),
        if (rdv != null) ...[
          InkWell(
            onTap: () => openAppointment(context, rdv.id),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${frTime(rdv.scheduledAt)} · ${o.whoOf(rdv)}\n${o.reasonOf(rdv)}',
                    style: TextStyle(fontSize: 14.5, height: 1.4, color: ink),
                  ),
                ),
                Icon(Icons.chevron_right, color: ink),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ConsultNow(rdv),
          const SizedBox(height: 8),
        ],
        MomentLines(m, light: light),
      ],
    );
  }
}

void openAppointment(BuildContext context, String id) => Navigator.of(context)
    .push(
      MaterialPageRoute<void>(
        builder: (_) => AppointmentScreen(appointmentId: id),
      ),
    );

/// Version C : la journée en un seul fil, du passé vers la suite.
class DayThread extends StatefulWidget {
  const DayThread(
    this.m, {
    super.key,
    required this.back,
    required this.onBack,
  });
  final MomentData m;
  final int back;
  final ValueChanged<int> onBack;

  @override
  State<DayThread> createState() => _DayThreadState();
}

class _DayThreadState extends State<DayThread> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.m, now = m.now, back = widget.back;
    final day = DateTime(now.year, now.month, now.day - back);
    final marks = dayMarks(
      entries: m.entries,
      transmissions: m.transmissions,
      childId: m.childId,
      day: day,
      now: now,
    );
    final today = back == 0;
    final shown = today && !_all && marks.length > 2
        ? marks.sublist(marks.length - 2)
        : marks;
    final rdv = today && m.moment == HomeMoment.rdv ? m.rdv : null;
    final care = today
        ? m.lines.where((l) => l.topic == 'garde' && l.at != null)
        : const <MomentLine>[];
    final next = [
      for (final l in care) l,
      if (today)
        for (final d in m.data.dosesOn(m.childId, now))
          if (!d.done && d.due.isAfter(now.subtract(const Duration(hours: 3))))
            doseLine(d, now),
    ]..sort((a, b) => a.at!.compareTo(b.at!));
    final other = [
      for (final l in m.lines)
        if (l.at == null && l.topic != 'journal' && l.prepKey == null) l,
    ];
    final night = today && m.moment == HomeMoment.nuit;
    return CoachTarget(
      id: 'home-moment',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DaySwitch(
              day: day,
              now: now,
              back: back,
              onBack: (b) {
                if (b >= 0 && b <= 60) widget.onBack(b);
              },
            ),
            if (shown.length < marks.length)
              TextButton(
                onPressed: () => setState(() => _all = true),
                child: Text('Voir les ${marks.length} notes du jour'),
              ),
            if (marks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  dayRemark(marks, Duration.zero, today: today),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: KColors.muted),
                ),
              ),
            for (final k in shown)
              _ThreadRow(
                time: frTime(k.start),
                color: markColor(k.row),
                tall: k.end != null,
                child: _entry(k),
              ),
            if (today)
              _NowRow(
                time: frTime(now),
                title: momentTitle(m),
                gradient: night ? nightGradient : accentGradient(),
                child: night
                    ? MomentLines(
                        _only((l) => l.topic == 'journal'),
                        light: true,
                      )
                    : rdv == null
                    ? null
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${frTime(rdv.scheduledAt)} · ${m.overview.whoOf(rdv)}',
                            style: const TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 8),
                          ConsultNow(rdv),
                          const SizedBox(height: 6),
                          MomentLines(_only((l) => l.at == null), light: true),
                        ],
                      ),
              ),
            for (final l in next)
              _ThreadRow(
                time: frTime(l.at!),
                color: l.late ? KColors.alert : KColors.muted,
                hollow: true,
                child: KokoSpot(
                  topic: l.topic!,
                  child: _Line(
                    line: l,
                    ink: KColors.ink,
                    muted: KColors.muted,
                    light: false,
                  ),
                ),
              ),
            if (today && rdv == null)
              for (final l in other)
                _ThreadRow(
                  time: '',
                  color: KColors.muted,
                  hollow: true,
                  child: _Line(
                    line: l,
                    ink: KColors.ink,
                    muted: KColors.muted,
                    light: false,
                  ),
                ),
          ],
        ),
      ),
    );
  }

  MomentData _only(bool Function(MomentLine l) keep) {
    final m = widget.m;
    return MomentData(
      moment: m.moment,
      lines: m.lines.where(keep).toList(),
      now: m.now,
      overview: m.overview,
      data: m.data,
      childId: m.childId,
      entries: m.entries,
      transmissions: m.transmissions,
      rdv: m.rdv,
    );
  }

  Widget _entry(DayMark k) => Row(
    children: [
      KBadge(k.row.glyph, size: 36),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          k.by == null ? k.label : '${k.by} : ${k.label}',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: KColors.ink,
          ),
        ),
      ),
    ],
  );
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow({
    required this.time,
    required this.color,
    required this.child,
    this.tall = false,
    this.hollow = false,
  });
  final String time;
  final Color color;
  final Widget child;

  /// Une durée (dodo) : un trait épais au lieu d'un point.
  final bool tall;
  final bool hollow;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      children: [
        SizedBox(
          width: 46,
          child: Text(
            time,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: KColors.muted,
            ),
          ),
        ),
        SizedBox(
          width: 18,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(width: 2, color: KColors.line),
              Container(
                width: 13,
                height: tall ? 34 : 13,
                decoration: BoxDecoration(
                  color: hollow ? KColors.card : color,
                  borderRadius: BorderRadius.circular(7),
                  border: hollow ? Border.all(color: color, width: 2.5) : null,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: child,
          ),
        ),
      ],
    ),
  );
}

class _NowRow extends StatelessWidget {
  const _NowRow({
    required this.time,
    required this.title,
    required this.gradient,
    this.child,
  });
  final String time, title;
  final Gradient gradient;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 6),
    decoration: BoxDecoration(
      gradient: gradient,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: kTitle(17, color: Colors.white)),
                ),
                Text(
                  time,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            ?child,
          ],
        ),
      ),
    ),
  );
}

/// Présentation comparée dans la démo, le temps du choix d'Elodie.
enum HomeLook { carte, ciel, fil }

HomeLook homeLook = HomeLook.carte;
