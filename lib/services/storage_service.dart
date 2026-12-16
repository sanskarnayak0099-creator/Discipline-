import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/daily_log.dart';
import '../models/habit.dart';
import '../models/main_goal.dart';
import '../models/scheduled_reminder.dart';

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  static const String _habitsBoxName = 'discipline_habits';
  static const String _logsBoxName = 'discipline_logs';
  static const String _remindersBoxName = 'discipline_reminders';
  static const String _metaBoxName = 'discipline_meta';
  static const String _mainGoalKey = 'main_goal';

  late Box<String> _habitsBox;
  late Box<String> _logsBox;
  late Box<String> _remindersBox;
  late Box<String> _metaBox;

  final ValueNotifier<int> dataVersion = ValueNotifier<int>(0);

  Future<void> init() async {
    await Hive.initFlutter();
    _habitsBox = await Hive.openBox<String>(_habitsBoxName);
    _logsBox = await Hive.openBox<String>(_logsBoxName);
    _remindersBox = await Hive.openBox<String>(_remindersBoxName);
    _metaBox = await Hive.openBox<String>(_metaBoxName);
  }

  void _notify() {
    dataVersion.value++;
  }

  static String dateKeyFromDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // -------------------- MAIN GOAL --------------------

  MainGoal getMainGoal() {
    final raw = _metaBox.get(_mainGoalKey);
    if (raw == null) {
      return const MainGoal(title: 'SET YOUR MAIN MISSION');
    }
    return MainGoal.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveMainGoal(MainGoal goal) async {
    await _metaBox.put(_mainGoalKey, jsonEncode(goal.toJson()));
    _notify();
  }

  // -------------------- HABITS --------------------

  List<Habit> getHabits() {
    final list = _habitsBox.values
        .map((raw) => Habit.fromJson(jsonDecode(raw) as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  Future<void> saveHabit(Habit habit) async {
    await _habitsBox.put(habit.id, jsonEncode(habit.toJson()));
    _notify();
  }

  Future<void> deleteHabit(String habitId) async {
    await _habitsBox.delete(habitId);
    for (final key in _logsBox.keys) {
      final raw = _logsBox.get(key);
      if (raw == null) continue;
      final log = DailyLog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (log.completedHabitIds.contains(habitId)) {
        final updated = log.copyWith(
          completedHabitIds: log.completedHabitIds.where((id) => id != habitId).toList(),
        );
        await _logsBox.put(key, jsonEncode(updated.toJson()));
      }
    }
    _notify();
  }

  // -------------------- DAILY LOGS --------------------

  DailyLog getLogForDate(DateTime date) {
    final key = dateKeyFromDate(date);
    final raw = _logsBox.get(key);
    if (raw == null) {
      return DailyLog(dateKey: key, completedHabitIds: const []);
    }
    return DailyLog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Map<String, DailyLog> getAllLogs() {
    final map = <String, DailyLog>{};
    for (final raw in _logsBox.values) {
      final log = DailyLog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      map[log.dateKey] = log;
    }
    return map;
  }

  Future<bool> toggleHabitCompletion(String habitId, DateTime date) async {
    final log = getLogForDate(date);
    final ids = List<String>.from(log.completedHabitIds);
    final bool nowCompleted;
    if (ids.contains(habitId)) {
      ids.remove(habitId);
      nowCompleted = false;
    } else {
      ids.add(habitId);
      nowCompleted = true;
    }
    final updated = log.copyWith(completedHabitIds: ids);
    await _logsBox.put(log.dateKey, jsonEncode(updated.toJson()));
    _notify();
    return nowCompleted;
  }

  Future<void> markHabitCompleted(String habitId, DateTime date) async {
    final log = getLogForDate(date);
    if (log.completedHabitIds.contains(habitId)) return;
    final ids = List<String>.from(log.completedHabitIds)..add(habitId);
    final updated = log.copyWith(completedHabitIds: ids);
    await _logsBox.put(log.dateKey, jsonEncode(updated.toJson()));
    _notify();
  }

  Future<bool> toggleManualDayTick(DateTime date) async {
    final log = getLogForDate(date);
    final nextVal = !log.manualDayTick;
    final updated = log.copyWith(manualDayTick: nextVal);
    await _logsBox.put(log.dateKey, jsonEncode(updated.toJson()));
    _notify();
    return nextVal;
  }

  bool isDayConsideredTicked(DateTime date) {
    final log = getLogForDate(date);
    if (log.manualDayTick) return true;
    final habits = getHabits();
    if (habits.isEmpty) return false;
    return log.completedHabitIds.length >= habits.length;
  }

  int getTotalTickedDays() {
    final habits = getHabits();
    int count = 0;
    for (final log in getAllLogs().values) {
      final allHabitsDone = habits.isNotEmpty && log.completedHabitIds.length >= habits.length;
      if (log.manualDayTick || allHabitsDone) {
        count++;
      }
    }
    return count;
  }

  // -------------------- SCHEDULED REMINDERS --------------------

  List<ScheduledReminder> getReminders() {
    final list = _remindersBox.values
        .map((raw) => ScheduledReminder.fromJson(jsonDecode(raw) as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return list;
  }

  List<ScheduledReminder> getRemindersForDate(DateTime date) {
    final key = dateKeyFromDate(date);
    return getReminders().where((r) => r.dateKey == key).toList();
  }

  Future<void> saveReminder(ScheduledReminder reminder) async {
    await _remindersBox.put(reminder.id, jsonEncode(reminder.toJson()));
    _notify();
  }

  Future<void> deleteReminder(String reminderId) async {
    await _remindersBox.delete(reminderId);
    _notify();
  }

  // -------------------- JSON BACKUP & RESTORE --------------------

  String exportBackupJson() {
    final payload = {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'mainGoal': getMainGoal().toJson(),
      'habits': getHabits().map((h) => h.toJson()).toList(),
      'logs': getAllLogs().values.map((l) => l.toJson()).toList(),
      'reminders': getReminders().map((r) => r.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importBackupJson(String jsonString) async {
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;

    await _habitsBox.clear();
    await _logsBox.clear();
    await _remindersBox.clear();
    await _metaBox.clear();

    if (decoded['mainGoal'] is Map<String, dynamic>) {
      final goal = MainGoal.fromJson(decoded['mainGoal'] as Map<String, dynamic>);
      await _metaBox.put(_mainGoalKey, jsonEncode(goal.toJson()));
    }

    if (decoded['habits'] is List) {
      for (final item in decoded['habits'] as List) {
        final habit = Habit.fromJson(item as Map<String, dynamic>);
        await _habitsBox.put(habit.id, jsonEncode(habit.toJson()));
      }
    }

    if (decoded['logs'] is List) {
      for (final item in decoded['logs'] as List) {
        final log = DailyLog.fromJson(item as Map<String, dynamic>);
        await _logsBox.put(log.dateKey, jsonEncode(log.toJson()));
      }
    }

    if (decoded['reminders'] is List) {
      for (final item in decoded['reminders'] as List) {
        final reminder = ScheduledReminder.fromJson(item as Map<String, dynamic>);
        await _remindersBox.put(reminder.id, jsonEncode(reminder.toJson()));
      }
    }

    _notify();
  }
}
