import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_plan.dart';

/// Programme les rappels sur le téléphone (Android). Fonctionne appli fermée
/// et sans internet ; rien n'est envoyé à un serveur.
class ReminderService {
  ReminderService._();
  static final instance = ReminderService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _exact = false;
  String _last = '';

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> _init() async {
    if (_ready) return true;
    if (!supported) return false;
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Paris'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    _exact = await android?.canScheduleExactNotifications() ?? false;
    if (!_exact) {
      await android?.requestExactAlarmsPermission();
      _exact = await android?.canScheduleExactNotifications() ?? false;
    }
    _ready = true;
    return true;
  }

  static const _channels = {
    ReminderKind.leave: ('kokoon_leave', 'Partir du travail'),
    ReminderKind.dose: ('kokoon_doses', 'Prises de traitement'),
    ReminderKind.appointment: ('kokoon_rdv', 'Rendez-vous'),
  };

  NotificationDetails _details(ReminderKind k) {
    final (id, name) = _channels[k]!;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        id,
        name,
        importance: Importance.max,
        priority: Priority.high,
        category: k == ReminderKind.leave
            ? AndroidNotificationCategory.alarm
            : AndroidNotificationCategory.reminder,
        // « Partir du travail » sonne comme une alarme, même en silencieux
        // selon les réglages du téléphone.
        audioAttributesUsage: k == ReminderKind.leave
            ? AudioAttributesUsage.alarm
            : AudioAttributesUsage.notification,
      ),
    );
  }

  /// Remplace tous les rappels programmés par [list].
  Future<void> sync(List<Reminder> list) async {
    if (!await _init()) return;
    final key = list.map((r) => '${r.id}${r.at}${r.title}${r.body}').join('|');
    if (key == _last) return;
    _last = key;
    await _plugin.cancelAll();
    for (final r in list) {
      await _plugin.zonedSchedule(
        id: r.id,
        scheduledDate: tz.TZDateTime.from(r.at, tz.local),
        notificationDetails: _details(r.kind),
        androidScheduleMode: _exact
            ? (r.kind == ReminderKind.leave
                  ? AndroidScheduleMode.alarmClock
                  : AndroidScheduleMode.exactAllowWhileIdle)
            : AndroidScheduleMode.inexactAllowWhileIdle,
        title: r.title,
        body: r.body,
      );
    }
  }

  /// Notification d'essai, dans 5 secondes.
  Future<bool> test() async {
    if (!await _init()) return false;
    await _plugin.zonedSchedule(
      id: 1,
      scheduledDate: tz.TZDateTime.now(tz.local)
          .add(const Duration(seconds: 5)),
      notificationDetails: _details(ReminderKind.leave),
      androidScheduleMode: _exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      title: 'Kokoon : test de rappel',
      body: 'Les rappels fonctionnent sur ce téléphone.',
    );
    return true;
  }

  Future<void> cancelAll() async {
    if (!await _init()) return;
    _last = '';
    await _plugin.cancelAll();
  }
}
