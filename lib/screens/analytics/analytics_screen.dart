import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/daily_log.dart';
import '../../models/habit.dart';
import '../../services/storage_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _compareMonthly = false;

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  double _dayIntensity(DateTime date, List<Habit> habits, Map<String, DailyLog> logs) {
    final key = StorageService.dateKeyFromDate(date);
    final log = logs[key];
    if (log == null) return 0.0;
    if (log.manualDayTick) return 1.0;
    if (habits.isEmpty) return 0.0;
    return (log.completedHabitIds.length / habits.length).clamp(0.0, 1.0);
  }

  bool _isDayCompleted(DateTime date, List<Habit> habits, Map<String, DailyLog> logs) {
    final key = StorageService.dateKeyFromDate(date);
    final log = logs[key];
    if (log == null) return false;
    if (log.manualDayTick) return true;
    if (habits.isEmpty) return false;
    return log.completedHabitIds.length >= habits.length;
  }

  double _averageIntensity(
    DateTime startInclusive,
    int days,
    List<Habit> habits,
    Map<String, DailyLog> logs,
  ) {
    if (days <= 0) return 0.0;
    double sum = 0.0;
    for (int i = 0; i < days; i++) {
      sum += _dayIntensity(startInclusive.add(Duration(days: i)), habits, logs);
    }
    return sum / days;
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService.instance;

    return ValueListenableBuilder<int>(
      valueListenable: storage.dataVersion,
      builder: (context, _, __) {
        final habits = storage.getHabits();
        final logs = storage.getAllLogs();
        final today = _today;

        // 30-day average completion
        final start30 = today.subtract(const Duration(days: 29));
        final completion30 = _averageIntensity(start30, 30, habits, logs);

        // Current streak (allowing today to be in progress if yesterday was completed)
        int currentStreak = 0;
        DateTime cursor = _isDayCompleted(today, habits, logs)
            ? today
            : today.subtract(const Duration(days: 1));
        while (_isDayCompleted(cursor, habits, logs)) {
          currentStreak++;
          cursor = cursor.subtract(const Duration(days: 1));
          if (currentStreak > 3650) break;
        }

        // Longest streak & total missed days over the last 365 days
        int longestStreak = 0;
        int runningStreak = 0;
        int totalMissedDays = 0;

        DateTime? firstActiveDate;
        for (final habit in habits) {
          final d = DateTime(habit.createdAt.year, habit.createdAt.month, habit.createdAt.day);
          if (firstActiveDate == null || d.isBefore(firstActiveDate)) {
            firstActiveDate = d;
          }
        }
        for (final key in logs.keys) {
          final parsed = DateTime.tryParse(key);
          if (parsed != null && (firstActiveDate == null || parsed.isBefore(firstActiveDate))) {
            firstActiveDate = parsed;
          }
        }

        final yearStart = today.subtract(const Duration(days: 364));
        for (int i = 0; i < 365; i++) {
          final d = yearStart.add(Duration(days: i));
          final done = _isDayCompleted(d, habits, logs);
          if (done) {
            runningStreak++;
            if (runningStreak > longestStreak) longestStreak = runningStreak;
          } else {
            runningStreak = 0;
            if (firstActiveDate != null && !d.isBefore(firstActiveDate) && d.isBefore(today)) {
              totalMissedDays++;
            }
          }
        }

        // Discipline Score (0–100): 75% from 30-day consistency + 25% from streak momentum (caps at 25 days)
        final streakFactor = (currentStreak / 25.0).clamp(0.0, 1.0);
        final int disciplineScore = ((completion30 * 75.0) + (streakFactor * 25.0)).round().clamp(0, 100);

        // High / Low Improvement comparison
        final int periodDays = _compareMonthly ? 30 : 7;
        final currentPeriodStart = today.subtract(Duration(days: periodDays - 1));
        final prevPeriodStart = currentPeriodStart.subtract(Duration(days: periodDays));

        final currentAvg = _averageIntensity(currentPeriodStart, periodDays, habits, logs) * 100;
        final prevAvg = _averageIntensity(prevPeriodStart, periodDays, habits, logs) * 100;
        final double delta = currentAvg - prevAvg;
        final bool isImproving = delta >= 0;

        return Scaffold(
          appBar: AppBar(
            title: const Text('ANALYTICS'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              // Discipline Score Hero Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 96,
                      height: 96,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 96,
                            height: 96,
                            child: CircularProgressIndicator(
                              value: disciplineScore / 100.0,
                              strokeWidth: 8,
                              backgroundColor: AppColors.surfaceElevated,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                disciplineScore >= 60 ? AppColors.accent : AppColors.missed,
                              ),
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          Text(
                            '$disciplineScore',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'DISCIPLINE SCORE',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _scoreVerdict(disciplineScore),
                            style: TextStyle(
                              color: disciplineScore >= 60
                                  ? AppColors.accent
                                  : AppColors.missed,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Calculated from 30-day routine consistency and active streak momentum.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4 Key Metric Cards
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.55,
                children: [
                  _MetricTile(
                    label: '30D COMPLETION',
                    value: '${(completion30 * 100).round()}%',
                    valueColor: AppColors.accent,
                    icon: Icons.pie_chart_outline_rounded,
                  ),
                  _MetricTile(
                    label: 'CURRENT STREAK',
                    value: '${currentStreak}d',
                    valueColor: AppColors.accent,
                    icon: Icons.local_fire_department_rounded,
                  ),
                  _MetricTile(
                    label: 'LONGEST STREAK',
                    value: '${longestStreak}d',
                    valueColor: AppColors.textPrimary,
                    icon: Icons.emoji_events_outlined,
                  ),
                  _MetricTile(
                    label: 'MISSED DAYS',
                    value: '$totalMissedDays',
                    valueColor: totalMissedDays > 0 ? AppColors.missed : AppColors.accent,
                    icon: Icons.cancel_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // High / Low Improvement Indicator
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
