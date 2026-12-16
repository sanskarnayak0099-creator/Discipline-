import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/scheduled_reminder.dart';
import '../../services/notification_service.dart';
import '../../services/storage_service.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isFutureDate(DateTime date) {
    return date.isAfter(_today);
  }

  void _changeMonth(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + delta, 1);
    });
  }

  void _jumpToToday() {
    HapticFeedback.selectionClick();
    final today = _today;
    setState(() {
      _focusedMonth = DateTime(today.year, today.month, 1);
      _selectedDate = today;
    });
  }

  Future<void> _toggleDayTick(DateTime date) async {
    if (_isFutureDate(date)) return;
    final ticked = await StorageService.instance.toggleManualDayTick(date);
    if (ticked) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _openAddReminderSheet(DateTime date) async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: AppColors.border),
      ),
      builder: (_) => _ReminderEditorSheet(date: date),
    );
  }

  Future<void> _toggleReminderComplete(ScheduledReminder reminder) async {
    final updated = reminder.copyWith(isCompleted: !reminder.isCompleted);
    await StorageService.instance.saveReminder(updated);
    if (updated.isCompleted) {
      await NotificationService.instance.cancelNotification(updated.notificationId);
      HapticFeedback.mediumImpact();
    } else {
      await NotificationService.instance.scheduleFutureReminder(updated);
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _deleteReminder(ScheduledReminder reminder) async {
    await NotificationService.instance.cancelNotification(reminder.notificationId);
    await StorageService.instance.deleteReminder(reminder.id);
    HapticFeedback.heavyImpact();
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService.instance;

    return ValueListenableBuilder<int>(
      valueListenable: storage.dataVersion,
      builder: (context, _, __) {
        final totalTickedDays = storage.getTotalTickedDays();
        final allReminders = storage.getReminders();
        final reminderDates = allReminders.map((r) => r.dateKey).toSet();
        final selectedReminders = storage.getRemindersForDate(_selectedDate);
        final selectedIsFuture = _isFutureDate(_selectedDate);
        final selectedIsTicked = storage.isDayConsideredTicked(_selectedDate);
        final selectedLog = storage.getLogForDate(_selectedDate);
        final habitsCount = storage.getHabits().length;

        final daysInMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
        final firstWeekdayOffset = _focusedMonth.weekday - 1; // Mon = 0 .. Sun = 6
        final totalCells = ((firstWeekdayOffset + daysInMonth + 6) ~/ 7) * 7;

        return Scaffold(
          appBar: AppBar(
            title: const Text('CALENDAR'),
            actions: [
              TextButton(
                onPressed: _jumpToToday,
                child: const Text(
                  'TODAY',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              // Total Ticked Days Banner
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Icon(
                        Icons.verified_rounded,
                        color: AppColors.accent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TOTAL TICKED DAYS',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Saved permanently offline',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      '$totalTickedDays',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Month Calendar Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => _changeMonth(-1),
                          icon: const
