import 'package:flutter/material.dart';

class HabitIconOption {
  final String key;
  final String label;
  final IconData icon;

  const HabitIconOption({
    required this.key,
    required this.label,
    required this.icon,
  });
}

class HabitIcons {
  static const List<HabitIconOption> all = [
    HabitIconOption(key: 'running', label: 'Running', icon: Icons.directions_run_rounded),
    HabitIconOption(key: 'reading', label: 'Reading', icon: Icons.menu_book_rounded),
    HabitIconOption(key: 'study', label: 'Study', icon: Icons.school_rounded),
    HabitIconOption(key: 'workout', label: 'Workout', icon: Icons.fitness_center_rounded),
    HabitIconOption(key: 'meditation', label: 'Meditation', icon: Icons.self_improvement_rounded),
    HabitIconOption(key: 'water', label: 'Water', icon: Icons.water_drop_rounded),
    HabitIconOption(key: 'coding', label: 'Coding', icon: Icons.code_rounded),
    HabitIconOption(key: 'sleep', label: 'Sleep', icon: Icons.bedtime_rounded),
    HabitIconOption(key: 'journaling', label: 'Journaling', icon: Icons.edit_note_rounded),
    HabitIconOption(key: 'no_phone', label: 'No-Phone', icon: Icons.phonelink_erase_rounded),
  ];

  static IconData fromKey(String key) {
    for (final option in all) {
      if (option.key == key) return option.icon;
    }
    return Icons.check_circle_outline_rounded;
  }

  static String labelFromKey(String key) {
    for (final option in all) {
      if (option.key == key) return option.label;
    }
    return 'Habit';
  }
}
