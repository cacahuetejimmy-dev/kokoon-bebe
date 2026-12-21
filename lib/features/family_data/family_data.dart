import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../core/models/child.dart';
import '../../core/models/childcare.dart';
import '../../core/models/family_event.dart';
import '../../core/models/treatment.dart';

/// Une prise prévue un jour donné, avec qui la donne et si elle est faite.
class ScheduledDose {
  const ScheduledDose({
    required this.treatment,
    required this.plan,
    required this.giver,
    required this.due,
    this.given,
  });
  final Treatment treatment;
  final DosePlan plan;

  /// Qui donne, « selon la garde » déjà résolu.
  final Giver giver;
  final DateTime due;
  final DoseGiven? given;

  String get id => DoseGiven.idFor(treatment.id, due, plan.slot);
  bool get done => given != null;
}

/// Données de la vie quotidienne de la famille : enfants, traitements,
/// prises, garde, calendrier. Calculs purs, faciles à tester.
class FamilyData {
  FamilyData({
    required this.children,
    required this.treatments,
    required this.doses,
    required this.carePlans,
    required this.events,
    required this.now,
  });

  final List<Child> children;
  final List<Treatment> treatments;
  final List<DoseGiven> doses;
  final List<CarePlan> carePlans;
  final List<FamilyEvent> events;
  final DateTime now;

  late final Map<String, DoseGiven> _dosesById = {
    for (final d in doses) d.id: d,
  };

  Child? child(String? id) => children.where((c) => c.id == id).firstOrNull;

  CarePlan? planOf(String childId) =>
      carePlans.where((p) => p.id == childId).firstOrNull;

  CareDay careDay(String childId, DateTime day) {
    final weekly =
        planOf(childId)?.dayOf(day) ?? CarePlan.defaultDays[day.weekday]!;
    final k = keeperOn(
      childId: childId,
      day: day,
      weekly: (_) => weekly.keeper,
      events: events,
    );
    return k == weekly.keeper ? weekly : CareDay(keeper: k);
  }

  Giver keeper(String childId, DateTime day) => careDay(childId, day).keeper;

  List<Treatment> activeTreatments(String? childId, DateTime day) => treatments
      .where(
        (t) => (childId == null || t.childId == childId) && t.isActiveOn(day),
      )
      .toList();

  /// Prises du jour, dans l'ordre des heures.
  List<ScheduledDose> dosesOn(String? childId, DateTime day) {
    final out = <ScheduledDose>[];
    for (final t in activeTreatments(childId, day)) {
      final keeperToday = keeper(t.childId, day);
      for (final p in t.plans) {
        final due = DateTime(day.year, day.month, day.day, 0, p.minutes);
        out.add(
          ScheduledDose(
            treatment: t,
            plan: p,
            giver: resolveGiver(
              planned: p.giver,
              slot: p.slot,
              keeper: keeperToday,
            ),
            due: due,
            given: _dosesById[DoseGiven.idFor(t.id, due, p.slot)],
          ),
        );
      }
    }
    out.sort((a, b) => a.due.compareTo(b.due));
    return out;
  }
}

/// Reconstruit l'écran quand l'une de ces données change.
class FamilyDataBuilder extends StatefulWidget {
  const FamilyDataBuilder({super.key, required this.builder});
  final Widget Function(BuildContext context, FamilyData data) builder;

  @override
  State<FamilyDataBuilder> createState() => _FamilyDataBuilderState();
}

class _FamilyDataBuilderState extends State<FamilyDataBuilder> {
  final _subs = <StreamSubscription<Object?>>[];
  AppSession? _session;
  List<Child>? _children;
  List<Treatment>? _treatments;
  List<DoseGiven>? _doses;
  List<CarePlan>? _plans;
  List<FamilyEvent>? _events;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = SessionScope.of(context);
    if (identical(s, _session)) return;
    _session = s;
    for (final x in _subs) {
      x.cancel();
    }
    _subs
      ..clear()
      ..add(
        s.children.watchItems().listen((v) => setState(() => _children = v)),
      )
      ..add(
        s.treatments.watchItems().listen(
          (v) => setState(() => _treatments = v),
        ),
      )
      ..add(s.doses.watchItems().listen((v) => setState(() => _doses = v)))
      ..add(s.carePlans.watchItems().listen((v) => setState(() => _plans = v)))
      ..add(s.events.watchItems().listen((v) => setState(() => _events = v)));
  }

  @override
  void dispose() {
    for (final x in _subs) {
      x.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_children == null ||
        _treatments == null ||
        _doses == null ||
        _plans == null ||
        _events == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final s = SessionScope.of(context);
    return widget.builder(
      context,
      FamilyData(
        children: _children!,
        treatments: _treatments!,
        doses: _doses!,
        carePlans: _plans!,
        events: _events!,
        now: s.clock(),
      ),
    );
  }
}

/// Coche une prise comme donnée (ou annule).
void markDose(BuildContext context, ScheduledDose d, {required bool given}) {
  final s = SessionScope.of(context);
  if (given) {
    s.doses.create(
      DoseGiven(
        s.doses.newMeta(id: d.id),
        childId: d.treatment.childId,
        treatmentId: d.treatment.id,
        slot: d.plan.slot,
        givenAt: s.clock(),
        givenByName: s.me.label,
      ),
    );
  } else if (d.given != null) {
    s.doses.softDelete(d.given!);
  }
}
