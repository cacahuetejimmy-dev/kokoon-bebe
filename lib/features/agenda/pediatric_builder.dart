import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../core/models/pediatric.dart';
import 'agenda_logic.dart';

/// Reconstruit l'écran à chaque changement des RDV, praticiens ou questions
/// de l'enfant affiché (y compris les saisies locales pas encore envoyées).
class PediatricBuilder extends StatefulWidget {
  const PediatricBuilder({super.key, required this.builder});
  final Widget Function(
    BuildContext context,
    PediatricOverview overview,
    bool pendingSync,
  )
  builder;

  @override
  State<PediatricBuilder> createState() => _PediatricBuilderState();
}

class _PediatricBuilderState extends State<PediatricBuilder> {
  final _subs = <StreamSubscription<Object?>>[];
  List<Appointment>? _appts;
  List<Practitioner>? _pros;
  List<PediatricQuestion>? _qs;
  bool _pending = false;
  AppSession? _session;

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
        s.appointments.watch().listen(
          (e) => setState(() {
            _appts = e.items;
            _pending = e.hasPendingWrites;
          }),
        ),
      )
      ..add(
        s.practitioners.watchItems().listen((e) => setState(() => _pros = e)),
      )
      ..add(
        s.questions.watch().listen(
          (e) => setState(() {
            _qs = e.items;
            _pending = _pending || e.hasPendingWrites;
          }),
        ),
      );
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
    final s = SessionScope.of(context);
    if (_appts == null || _pros == null || _qs == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return ValueListenableBuilder<String?>(
      valueListenable: s.selectedChildId,
      builder: (context, childId, _) {
        final o = PediatricOverview(
          appointments: _appts!
              .where((a) => childId == null || a.childId == childId)
              .toList(),
          practitioners: {for (final p in _pros!) p.id: p},
          questions: _qs!
              .where((q) => childId == null || q.childId == childId)
              .toList(),
          now: s.clock(),
        );
        return widget.builder(context, o, _pending);
      },
    );
  }
}
