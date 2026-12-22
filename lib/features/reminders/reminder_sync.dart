import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../family_data/family_data.dart';
import 'reminder_plan.dart';
import 'reminder_service.dart';

/// Garde les rappels du téléphone à jour : à chaque changement de garde, de
/// traitement ou de RDV, la semaine à venir est reprogrammée.
class ReminderSync extends StatelessWidget {
  const ReminderSync({super.key, required this.demo});

  /// En démo, aucun rappel n'est programmé.
  final bool demo;

  @override
  Widget build(BuildContext context) {
    if (!ReminderService.supported || demo) return const SizedBox.shrink();
    final s = SessionScope.of(context);
    return ListenableBuilder(
      listenable: s.prefs,
      builder: (context, _) => FamilyDataBuilder(
        builder: (context, data) {
          final p = s.prefs;
          final list = planReminders(
            data,
            meLabel: s.me.label,
            now: s.clock(),
            leave: p.remindLeave,
            doses: p.remindDoses,
            appointments: p.remindRdv,
          );
          ReminderService.instance.sync(list).ignore();
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
