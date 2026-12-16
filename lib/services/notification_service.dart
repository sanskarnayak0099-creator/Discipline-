import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/habit.dart';
import '../models/scheduled_reminder.dart';
import 'storage_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String _habitChannelId = 'discipline_habits_channel';
  static const String _reminderChannelId = 'discipline_reminders_channel';
  static const String _testChannelId = 'discipline_test_channel';

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    try {
      final String localTz = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTz));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(initSettings);
    await requestPermissions();
    _initialized = true;
  }

  Future<void> requestPermissions() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;
    await androidPlugin.requestNotificationsPermission();
    await androidPlugin.requestExactAlarmsPermission();
  }

  NotificationDetails _details({
    required String channelId,
    required String channelName,
    required String channelDesc,
  }) {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
      playSound: true,
      category: AndroidNotificationCategory.alarm,
    );
    return NotificationDetails(android: androidDetails);
  }

  Future<void> scheduleDailyHabit(Habit habit) async {
    await cancelNotification(habit.notificationId);
    if (!habit.hasReminder) return;

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      habit.reminderHour!,
      habit.reminderMinute!,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      habit.notificationId,
      'DISCIPLINE // ${habit.title}',
      'Time to execute your daily habit.',
      scheduled,
      _details(
        channelId: _habitChannelId,
        channelName: 'Daily Habit Reminders',
        channelDesc: 'Exact-time daily reminders for your habits',
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> scheduleFutureReminder(ScheduledReminder reminder) async {
    await cancelNotification(reminder.notificationId);
    if (reminder.isCompleted) return;

    final scheduled = tz.TZDateTime.from(reminder.scheduledAt, tz.local);
    if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) return;

    await _plugin.zonedSchedule(
      reminder.notificationId,
      'REMINDER // ${reminder.title}',
      reminder.note.isNotEmpty ? reminder.note : 'Scheduled task from Discipline.',
      scheduled,
      _details(
        channelId: _reminderChannelId,
        channelName: 'Scheduled Date Reminders',
        channelDesc: 'Exact future date and time task notifications',
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> scheduleTestNotification5Sec() async {
    await requestPermissions();
    final scheduled = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
    await _plugin.zonedSchedule(
      999999,
      'DISCIPLINE // System Check',
      'Exact alarm notifications are working properly on your device.',
      scheduled,
      _details(
        channelId: _testChannelId,
        channelName: 'System Test Alerts',
        channelDesc: 'Verifies exact alarm delivery on this phone',
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelNotification(int id) async {
    await _plugin.cancel(id);
  }

  Future<void> rescheduleAllFromStorage() async {
    await _plugin.cancelAll();
    final storage = StorageService.instance;
    for (final habit in storage.getHabits()) {
      if (habit.hasReminder) {
        await scheduleDailyHabit(habit);
      }
    }
    for (final reminder in storage.getReminders()) {
      if (!reminder.isCompleted && reminder.scheduledAt.isAfter(DateTime.now())) {
        await scheduleFutureReminder(reminder);
      }
    }
  }
}
