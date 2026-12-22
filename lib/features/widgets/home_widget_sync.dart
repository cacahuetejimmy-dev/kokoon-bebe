import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../core/models/pediatric.dart';
import '../../core/models/treatment.dart';
import '../agenda/care_tab.dart';
import '../family_data/family_data.dart';

/// Contenu du widget d'écran d'accueil Android : l'essentiel du jour.
class WidgetContent {
  const WidgetContent({
    required this.title,
    required this.care,
    required this.leave,
    required this.rdv,
    required this.doses,
  });
  final String title;
  final String care;
  final String leave;
  final String rdv;
  final String doses;

  Map<String, String> toMap() => {
    'kk_title': title,
    'kk_care': care,
    'kk_leave': leave,
    'kk_rdv': rdv,
    'kk_doses': doses,
  };
}

WidgetContent widgetContent(FamilyData data, String childId, DateTime now) {
  final kid = data.child(childId);
  final today = DateTime(now.year, now.month, now.day);
  final mins = now.hour * 60 + now.minute;
  // Après l'heure de récupération, on montre déjà demain.
  var day = data.careDay(childId, today);
  var label = 'Aujourd’hui';
  if (day.pickMinutes != null && mins >= day.pickMinutes! || now.hour >= 20) {
    day = data.careDay(childId, today.add(const Duration(days: 1)));
    label = 'Demain';
  }
  final care = !day.away
      ? '$label : à la maison'
      : '$label : ${day.keeper.label} · dépose ${day.dropBy ?? '?'} ${hm(day.dropMinutes)} · récupère ${day.pickBy ?? '?'} ${hm(day.pickMinutes)}';
  final reminder = data.planOf(childId)?.leaveReminderMinutes ?? 40;
  final leaveMin = day.away ? leaveAt(day, reminder) : null;
  final leave = leaveMin == null
      ? ''
      : 'Partir du travail à ${hm(leaveMin)} (${day.pickBy ?? ''})'.replaceAll(
          ' ()',
          '',
        );

  final next =
      data.appointments
          .where(
            (a) =>
                a.childId == childId &&
                a.status == AppointmentStatus.planned &&
                a.scheduledAt.isAfter(now),
          )
          .toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  final rdv = next.isEmpty
      ? 'Aucun RDV prévu'
      : 'RDV ${frDayShort(next.first.scheduledAt)} ${frTime(next.first.scheduledAt)} · ${data.practitionerOf(next.first)?.name ?? 'Pédiatre'}';

  final todo = data.dosesOn(childId, today).where((d) => !d.done).toList();
  final doses = todo.isEmpty
      ? 'Aucune prise à donner aujourd’hui'
      : '${todo.length} prise${todo.length > 1 ? 's' : ''} à donner · prochaine ${frTime(todo.first.due)} ${todo.first.treatment.medication}';

  return WidgetContent(
    title: kid == null ? 'Kokoon Bébé' : 'Kokoon · ${kid.firstName}',
    care: care,
    leave: leave,
    rdv: rdv,
    doses: doses,
  );
}

/// Tient le widget Android à jour à chaque changement de données.
class HomeWidgetSync extends StatelessWidget {
  const HomeWidgetSync({super.key, required this.demo});
  final bool demo;

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context) {
    if (!supported || demo) return const SizedBox.shrink();
    final s = SessionScope.of(context);
    return ValueListenableBuilder<String?>(
      valueListenable: s.selectedChildId,
      builder: (context, childId, _) => FamilyDataBuilder(
        builder: (context, data) {
          if (childId != null) _push(widgetContent(data, childId, s.clock()));
          return const SizedBox.shrink();
        },
      ),
    );
  }

  static String? _last;

  static Future<void> _push(WidgetContent c) async {
    final m = c.toMap();
    final key = m.values.join('|');
    if (key == _last) return;
    _last = key;
    try {
      for (final e in m.entries) {
        await HomeWidget.saveWidgetData<String>(e.key, e.value);
      }
      await HomeWidget.updateWidget(
        qualifiedAndroidName: 'fr.kokoonbebe.kokoon_bebe.KokoonWidget',
      );
    } catch (_) {
      // Pas de widget posé, ou plateforme sans widget : rien à faire.
    }
  }
}
