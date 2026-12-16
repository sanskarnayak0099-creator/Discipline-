import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/constants/habit_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../models/habit.dart';
import '../../services/storage_service.dart';
import 'focus_timer_screen.dart';
import 'widgets/goal_banner.dart';
import 'widgets/habit_editor_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _openHabitEditor(BuildContext context, {Habit? habit}) async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: AppColors.border),
      ),
      builder: (_) => HabitEditorSheet(existingHabit: habit),
    );
  }

  Future<void> _toggleHabit(Habit habit) async {
    final completed = await StorageService.instance.toggleHabitCompletion(
      habit.id,
      DateTime.now(),
    );
    if (completed) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  void _openFocusTimer(BuildContext context, Habit habit) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FocusTimerScreen(habit: habit),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final storage = StorageService.instance;

    return ValueListenableBuilder<int>(
      valueListenable: storage.dataVersion,
      builder: (context, _, __) {
        final goal = storage.getMainGoal();
        final habits = storage.getHabits();
        final todayLog = storage.getLogForDate(DateTime.now());
        final completedSet = todayLog.completedHabitIds.toSet();
        final completedCount = habits.where((h) => completedSet.contains(h.id)).length;
        final double ratio = habits.isEmpty ? 0.0 : completedCount / habits.length;

        return Scaffold(
          appBar: AppBar(
            title: const Text('DISCIPLINE'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    DateFormat('EEE, dd MMM').format(DateTime.now()).toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: GoalBanner(goal: goal),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Text(
                          'DAILY ROUTINE',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$completedCount / ${habits.length} DONE',
                          style: TextStyle(
                            color: completedCount == habits.length && habits.isNotEmpty
                                ? AppColors.accent
                                : AppColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 5,
                        backgroundColor: AppColors.surfaceElevated,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: habits.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.shield_outlined,
                                size: 48,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'No daily habits yet',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Tap + ADD HABIT to build your daily protocol.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: habits.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final habit = habits[index];
                          final isDone = completedSet.contains(habit.id);

                          return _HabitCard(
                            habit: habit,
                            isDone: isDone,
                            onToggle: () => _toggleHabit(habit),
                            onEdit: () => _openHabitEditor(context, habit: habit),
                            onFocus: () => _openFocusTimer(context, habit),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openHabitEditor(context),
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.background,
            icon: const Icon(Icons.add_rounded, size: 22),
            label: const Text(
              'ADD HABIT',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.6),
            ),
          ),
        );
      },
    );
  }
}

class _HabitCard extends StatelessWidget {
  final Habit habit;
  final bool isDone;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onFocus;

  const _HabitCard({
    required this.habit,
    required this.isDone,
    required this.onToggle,
    required this.onEdit,
    required this.onFocus,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isDone ? AppColors.accent.withValues(alpha: 0.08) : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDone ? AppColors.accent.withValues(alpha: 0.5) : AppColors.border,
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onToggle,
        onLongPress: onEdit,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isDone
                      ? AppColors.accent.withValues(alpha: 0.16)
                      : AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDone ? AppColors.accent : AppColors.border,
                  ),
                ),
                child: Icon(
                  HabitIcons.fromKey(habit.iconKey),
                  color: isDone ? AppColors.accent : AppColors.textPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.title,
                      style: TextStyle(
                        color: isDone ? AppColors.textSecondary : AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        decoration: isDone ? TextDecoration.lineThrough : null,
                        decorationColor: AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (habit.hasReminder) ...[
                          const Icon(
                            Icons.alarm_rounded,
                            size: 12,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            habit.formattedReminder,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Text(
                          '${habit.focusMinutes}m focus',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onFocus,
                icon: const Icon(Icons.timer_outlined, size: 20),
                color: AppColors.textSecondary,
                tooltip: 'Start Focus Timer',
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.more_vert_rounded, size: 18),
                color: AppColors.textMuted,
                tooltip: 'Edit Habit',
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: isDone ? AppColors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDone ? AppColors.accent : AppColors.textMuted,
                    width: 2,
                  ),
                ),
                child: isDone
                    ? const Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: AppColors.background,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
