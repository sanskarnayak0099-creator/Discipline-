import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/habit_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/habit.dart';
import '../../../services/notification_service.dart';
import '../../../services/storage_service.dart';

class HabitEditorSheet extends StatefulWidget {
  final Habit? existingHabit;

  const HabitEditorSheet({super.key, this.existingHabit});

  @override
  State<HabitEditorSheet> createState() => _HabitEditorSheetState();
}

class _HabitEditorSheetState extends State<HabitEditorSheet> {
  late final TextEditingController _titleController;
  late String _selectedIconKey;
  TimeOfDay? _reminderTime;
  late int _focusMinutes;

  static const List<int> _focusPresets = [10, 15, 25, 45, 60];

  bool get _isEditing => widget.existingHabit != null;

  @override
  void initState() {
    super.initState();
    final h = widget.existingHabit;
    _titleController = TextEditingController(text: h?.title ?? '');
    _selectedIconKey = h?.iconKey ?? HabitIcons.all.first.key;
    _focusMinutes = h?.focusMinutes ?? 25;
    if (h != null && h.hasReminder) {
      _reminderTime = TimeOfDay(hour: h.reminderHour!, minute: h.reminderMinute!);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? const TimeOfDay(hour: 6, minute: 0),
      builder: (context, child) {
        return Theme(
          data: AppTheme.darkTheme.copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.accent,
              onPrimary: AppColors.background,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _reminderTime = picked);
    }
  }

  Future<void> _saveHabit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final habit = Habit(
      id: widget.existingHabit?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      iconKey: _selectedIconKey,
      reminderHour: _reminderTime?.hour,
      reminderMinute: _reminderTime?.minute,
      focusMinutes: _focusMinutes,
      createdAt: widget.existingHabit?.createdAt ?? DateTime.now(),
    );

    await StorageService.instance.saveHabit(habit);
    if (habit.hasReminder) {
      await NotificationService.instance.scheduleDailyHabit(habit);
    } else {
      await NotificationService.instance.cancelNotification(habit.notificationId);
    }

    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _deleteHabit() async {
    final habit = widget.existingHabit;
    if (habit == null) return;

    await NotificationService.instance.cancelNotification(habit.notificationId);
    await StorageService.instance.deleteHabit(habit.id);
    HapticFeedback.heavyImpact();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _isEditing ? 'EDIT HABIT' : 'NEW DAILY HABIT',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const Spacer(),
              if (_isEditing)
                IconButton(
                  onPressed: _deleteHabit,
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.missed),
                  tooltip: 'Delete Habit',
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            autofocus: !_isEditing,
            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'e.g., 5km Morning Run',
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'ICON',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: HabitIcons.all.map((opt) {
              final selected = opt.key == _selectedIconKey;
              return InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedIconKey = opt.key);
                },
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.accent.withValues(alpha: 0.14)
                        : AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? AppColors.accent : AppColors.border,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        opt.icon,
                        size: 16,
                        color: selected ? AppColors.accent : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        opt.label,
                        style: TextStyle(
                          color: selected ? AppColors.accent : AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Text(
            'DAILY EXACT REMINDER',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickReminderTime,
                  icon: const Icon(Icons.alarm_rounded, size: 18),
                  label: Text(
                    _reminderTime == null
                        ? 'Set Reminder Time (Optional)'
                        : _reminderTime!.format(context),
                  ),
                ),
              ),
              if (_reminderTime != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => setState(() => _reminderTime = null),
                  icon: const Icon(Icons.close_rounded, color: AppColors.missed),
                  tooltip: 'Clear reminder',
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'FOCUS TIMER DURATION',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: _focusPresets.map((mins) {
              final selected = mins == _focusMinutes;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _focusMinutes = mins);
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.accent.withValues(alpha: 0.14)
                            : AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? AppColors.accent : AppColors.border,
                        ),
                      ),
                      child: Text(
                        '${mins}m',
                        style: TextStyle(
                          color: selected ? AppColors.accent : AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saveHabit,
              child: Text(_isEditing ? 'UPDATE HABIT' : 'CREATE HABIT'),
            ),
          ),
        ],
      ),
    );
  }
}
