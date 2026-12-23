import '../../core/models/family.dart';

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
    required this.baby,
  });

  /// « Le mot de bébé » : la phrase fun du petit widget.
  final String baby;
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
    'kk_baby': baby,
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
      : '$label : ${day.keeper.label} · dépose ${FamilyWords.whoOrNull(day.dropBy) ?? '?'} ${hm(day.dropMinutes)} · récupère ${FamilyWords.whoOrNull(day.pickBy) ?? '?'} ${hm(day.pickMinutes)}';
  final reminder = data.planOf(childId)?.leaveReminderMinutes ?? 40;
  final leaveMin = day.away ? leaveAt(day, reminder) : null;
  final leave = leaveMin == null
      ? ''
      : 'Partir du travail à ${hm(leaveMin)} (${FamilyWords.whoOrNull(day.pickBy) ?? ''})'
            .replaceAll(' ()', '');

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
      : 'RDV ${frDayShort(next.first.scheduledAt)} ${frTime(next.first.scheduledAt)} · ${next.first.whoLabel(data.practitionerOf(next.first))}';

  final todo = data.dosesOn(childId, today).where((d) => !d.done).toList();
  final doses = todo.isEmpty
      ? 'Aucune prise à donner aujourd’hui'
      : '${todo.length} prise${todo.length > 1 ? 's' : ''} à donner · prochaine ${frTime(todo.first.due)} ${todo.first.treatment.medication}';

  final name = kid?.firstName ?? 'Bébé';
  final todayCare = data.careDay(childId, today);
  final pickToday = todayCare.pickMinutes;
  final String baby;
  if (todayCare.away && pickToday != null && mins < pickToday) {
    baby =
        'Ce soir, c’est ${FamilyWords.whoOrNull(todayCare.pickBy) ?? 'quelqu’un'} qui vient me chercher '
        '${todayCare.keeper == Giver.creche ? 'à la crèche ' : 'chez ${todayCare.keeper.label.toLowerCase()} '}'
        'à ${hm(pickToday)} ! 🎉';
  } else if (day.away) {
    baby =
        'Demain, ${FamilyWords.whoOrNull(day.dropBy) ?? 'on'} me dépose '
        '${day.keeper == Giver.creche ? 'à la crèche' : 'chez ${day.keeper.label.toLowerCase()}'}'
        '${day.dropMinutes == null ? '' : ' à ${hm(day.dropMinutes)}'}. Bonne nuit ! 🌙';
  } else if (label == 'Demain') {
    baby = 'Demain, je reste avec vous à la maison ! 🏡';
  } else {
    baby = 'Aujourd’hui, je reste avec vous à la maison ! 🏡';
  }

  return WidgetContent(
    baby: '$name : « $baby »',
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

  /// Coupé pendant les tests (aucun widget natif à piloter).
  static bool disabled = false;

  static bool get supported =>
      !disabled && !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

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
      for (final w in [
        'KokoonWidget',
        'KokoonQuickWidget',
        'KokoonBabyWidget',
      ]) {
        await HomeWidget.updateWidget(
          qualifiedAndroidName: 'fr.kokoonbebe.kokoon_bebe.$w',
        );
      }
    } catch (_) {
      // Pas de widget posé, ou plateforme sans widget : rien à faire.
    }
  }
}
