import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../core/models/child.dart';
import '../../core/models/childcare.dart';
import '../../core/models/family_event.dart';
import '../../core/models/pediatric.dart';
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
    this.appointments = const [],
    this.customCategories = const [],
    this.practitioners = const [],
  });

  final List<Appointment> appointments;
  final List<CustomCategory> customCategories;

  List<EventCategory> get categories => [
    ...EventCategory.builtIn,
    for (final c in customCategories) c.asCategory,
  ];
  EventCategory categoryOf(String key) =>
      EventCategory.of(key, [for (final c in customCategories) c.asCategory]);
  final List<Practitioner> practitioners;

  /// Couleur d'un enfant (pastilles du calendrier familial).
  Color colorOf(String childId) {
    const palette = [
      Color(0xFF5E7C46),
      Color(0xFFC0703A),
      Color(0xFF4E8FB8),
      Color(0xFF8B6BB8),
    ];
    final i = children.indexWhere((c) => c.id == childId);
    return palette[(i < 0 ? 0 : i) % palette.length];
  }

  Practitioner? practitionerOf(Appointment a) =>
      practitioners.where((p) => p.id == a.practitionerId).firstOrNull;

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
  List<Appointment>? _appts;
  List<Practitioner>? _pros;
  List<CustomCategory>? _cats;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = SessionScope.of(context);
    if (identical(s, _session)) return;
    _session = s;
    for (final x in _subs) {
      x.cancel();
    }
    _subs.clear();
    if (s.me.isParent) {
      _subs
        ..add(
          s.children.watchItems().listen((v) => setState(() => _children = v)),
        )
        ..add(
          s.treatments.watchItems().listen(
            (v) => setState(() => _treatments = v),
          ),
        )
        ..add(s.doses.watchItems().listen((v) => setState(() => _doses = v)))
        ..add(
          s.appointments.watchItems().listen((v) => setState(() => _appts = v)),
        )
        ..add(
          s.practitioners.watchItems().listen((v) => setState(() => _pros = v)),
        )
        ..add(
          s.categories.watchItems().listen((v) => setState(() => _cats = v)),
        );
    } else {
      // Invité : seulement les enfants confiés, comme l'exigent les règles.
      final ids = s.me.scope?.childIds ?? const <String>[];
      _appts = const [];
      _pros = const [];
      _cats = const [];
      if (ids.isEmpty) {
        _children = const [];
        _treatments = const [];
        _doses = const [];
      } else {
        _subs
          ..add(
            s.children
                .watch(
                  query: (q) => q.where(FieldPath.documentId, whereIn: ids),
                )
                .listen((v) => setState(() => _children = v.items)),
          )
          ..add(
            s.treatments
                .watch(query: (q) => q.where('childId', whereIn: ids))
                .listen((v) => setState(() => _treatments = v.items)),
          )
          ..add(
            s.doses
                .watch(query: (q) => q.where('childId', whereIn: ids))
                .listen((v) => setState(() => _doses = v.items)),
          );
      }
    }
    _subs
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
        _events == null ||
        _appts == null ||
        _pros == null ||
        _cats == null) {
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
        appointments: _appts!,
        practitioners: _pros!,
        customCategories: _cats!,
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
