import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../budget/day_summary.dart';

abstract class DayEndScheduler {
  /// Replaces any pending day-end notification with [summary] at [localTime].
  Future<void> scheduleAt(DateTime localTime, DaySummary summary);

  /// Shows [summary] right away without touching the scheduled one (used to test notifications).
  Future<void> showNow(DaySummary summary);
}

class LocalDayEndScheduler implements DayEndScheduler {
  static const _id = 1;
  static const _testId = 2; // separate slot so a test never cancels tonight's summary
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Asks for notification permission on Android 13+ the first time.
  Future<void> init() async {
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    _ready = true;
  }

  @override
  Future<void> scheduleAt(DateTime localTime, DaySummary summary) async {
    if (!_ready) return;
    await _plugin.zonedSchedule(
      id: _id,
      // UTC instant of the local time, so no time-zone lookup is needed.
      scheduledDate: tz.TZDateTime.from(localTime.toUtc(), tz.UTC),
      title: summary.title,
      body: summary.body,
      notificationDetails: _details(summary),
      // Inexact is fine for "around 10 pm" and needs no exact-alarm permission.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> showNow(DaySummary summary) async {
    if (!_ready) return;
    await _plugin.show(id: _testId, title: summary.title, body: summary.body, notificationDetails: _details(summary));
  }

  NotificationDetails _details(DaySummary s) => NotificationDetails(
        android: AndroidNotificationDetails(
          'day_end',
          'Day-end summary',
          channelDescription: 'Your spending summary around 10 pm',
          styleInformation: BigTextStyleInformation(s.body),
        ),
      );
}
