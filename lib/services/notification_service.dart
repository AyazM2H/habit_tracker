import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz_data.initializeTimeZones();
    final currentTimeZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(currentTimeZone.identifier));

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings: initSettings);

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();
  }

  // Stable FNV-1a hash (String.hashCode can change between Dart versions).
  int _stableHash(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }

  // weekday 0 = daily alarm, 1..7 = Mon..Sun alarms
  int _idFor(String habitId, int weekday) =>
      (_stableHash(habitId) & 0x7FFFFFF) * 10 + weekday;

  // ID scheme used before custom days existed, kept only to clean up old test reminders.
  int _legacyIdFor(String habitId) => habitId.hashCode & 0x7FFFFFFF;

  /// [weekdays] empty = every day; otherwise 1=Mon ... 7=Sun.
  Future<void> scheduleReminder({
    required String habitId,
    required String habitName,
    required int hour,
    required int minute,
    List<int> weekdays = const [],
  }) async {
    // Clear any previous schedule first (time or days may have changed).
    await cancelReminder(habitId);

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'habit_reminders',
        'Habit Reminders',
        channelDescription: 'Reminders for your habits',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    if (weekdays.isEmpty) {
      await _plugin.zonedSchedule(
        id: _idFor(habitId, 0),
        title: 'Habit reminder',
        body: 'Time for: $habitName',
        scheduledDate: _nextInstance(hour, minute),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } else {
      for (final day in weekdays) {
        await _plugin.zonedSchedule(
          id: _idFor(habitId, day),
          title: 'Habit reminder',
          body: 'Time for: $habitName',
          scheduledDate: _nextInstance(hour, minute, weekday: day),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    }
  }

  Future<void> cancelReminder(String habitId) async {
    for (int day = 0; day <= 7; day++) {
      await _plugin.cancel(id: _idFor(habitId, day));
    }
    await _plugin.cancel(id: _legacyIdFor(habitId));
  }

  tz.TZDateTime _nextInstance(int hour, int minute, {int? weekday}) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    while (scheduled.isBefore(now) ||
        (weekday != null && scheduled.weekday != weekday)) {
      scheduled = tz.TZDateTime(
          tz.local, scheduled.year, scheduled.month, scheduled.day + 1, hour, minute);
    }
    return scheduled;
  }
}