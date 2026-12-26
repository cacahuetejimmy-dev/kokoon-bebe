import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/models/treatment.dart';
import '../family_data/family_data.dart';
import '../../app/haptics.dart';

/// Une prise à cocher. Cochée une fois, elle l'est pour toute la famille.
class DoseTile extends StatelessWidget {
  const DoseTile({super.key, required this.dose, this.showChild});
  final ScheduledDose dose;
  final String? showChild;

  @override
  Widget build(BuildContext context) {
    final d = dose;
    final now = SessionScope.of(context).clock();
    final late = !d.done && now.isAfter(d.due.add(const Duration(minutes: 30)));
    final viaGarde = d.plan.giver == Giver.selonGarde;
    return Material(
      color: d.done ? KColors.soft : KColors.card,
      borderRadius: BorderRadius.circular(KColors.radius * 0.75),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KColors.radius * 0.75),
        ),
        leading: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              d.plan.time,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            Text(
              d.plan.slot.label,
              style: TextStyle(fontSize: 11, color: KColors.muted),
            ),
          ],
        ),
        title: Text(
          [
            ?showChild,
            '${d.treatment.medication} · ${d.treatment.dose}',
          ].join(' · '),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          d.done
              ? 'Donné par ${d.given!.givenByName} à ${frTime(d.given!.givenAt)}'
              : '${d.giver.label}${viaGarde ? ' (selon la garde)' : ''}${late ? ' · en retard' : ''}',
          style: TextStyle(
            color: d.done
                ? KColors.sageDark
                : (late ? KColors.alert : KColors.muted),
            fontWeight: late || d.done ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
        trailing: IconButton(
          tooltip: d.done ? 'Annuler' : 'Marquer comme donné',
          iconSize: 32,
          icon: Icon(
            d.done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: d.done ? KColors.sageDark : KColors.muted,
          ),
          onPressed: () {
            if (!d.done) Haptics.success(context);
            markDose(context, d, given: !d.done);
          },
        ),
      ),
    );
  }
}
