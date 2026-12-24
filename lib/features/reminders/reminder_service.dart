import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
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
        android: AndroidInitializationSettings('ic_notification'),
      ),
      // Notification touchée pendant que l'appli tourne.
      onDidReceiveNotificationResponse: (r) => collect(tapped: r),
    );
    // À chaque retour dans l'appli, Koko remontre les rappels arrivés.
    _life = AppLifecycleListener(onResume: () => collect().ignore());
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
    final launch = await _plugin.getNotificationAppLaunchDetails();
    await collect(
      tapped: launch?.didNotificationLaunchApp ?? false
          ? launch!.notificationResponse
          : null,
    );
    return true;
  }

  // Gardé pour que l'écoute du retour dans l'appli reste active.
  // ignore: unused_field
  AppLifecycleListener? _life;

  static ReminderKind _kindOf(String? channelOrPayload) =>
      ReminderKind.values
          .where((k) => k.name == channelOrPayload)
          .firstOrNull ??
      _channels.entries
          .where((e) => e.value.$1 == channelOrPayload)
          .firstOrNull
          ?.key ??
      ReminderKind.dose;

  /// Regarde les rappels arrivés (ceux qui allument le point sur l'icône) et
  /// les confie à Koko, puis les retire du téléphone : vus dans l'appli.
  Future<void> collect({NotificationResponse? tapped}) async {
    if (!_ready) return;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    List<ActiveNotification> shown = const [];
    try {
      shown = await android?.getActiveNotifications() ?? const [];
    } catch (_) {}
    shown = shown.where((n) => n.id != null && n.title != null).toList();
    ReminderNotice? notice;
    if (tapped != null) {
      final same = shown.where((n) => n.id == tapped.id).firstOrNull;
      notice = ReminderNotice(
        kind: _kindOf(tapped.payload ?? same?.channelId),
        title: same?.title ?? 'Rappel',
        body: same?.body ?? '',
        count: math.max(1, shown.length),
      );
    } else if (shown.isNotEmpty) {
      // Les traitements d'abord, puis le plus récent.
      final pick =
          shown
              .where((n) => _kindOf(n.channelId) == ReminderKind.dose)
              .lastOrNull ??
          shown.last;
      notice = ReminderNotice(
        kind: _kindOf(pick.payload ?? pick.channelId),
        title: pick.title!,
        body: pick.body ?? '',
        count: shown.length,
      );
    }
    if (notice != null) reminderNotice.value = notice;
    if (shown.isEmpty) return;
    for (final n in shown) {
      await _plugin.cancel(id: n.id!, tag: n.tag);
    }
    // Un numéro retiré peut avoir été réutilisé par un rappel à venir :
    // on reprogramme la liste en cours.
    final list = _list;
    if (list != null) {
      _last = '';
      await sync(list);
    }
  }

  List<Reminder>? _list;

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
    _list = list;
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
        payload: r.kind.name,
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
