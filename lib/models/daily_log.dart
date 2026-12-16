class DailyLog {
  final String dateKey; // YYYY-MM-DD
  final List<String> completedHabitIds;
  final bool manualDayTick;

  const DailyLog({
    required this.dateKey,
    required this.completedHabitIds,
    this.manualDayTick = false,
  });

  DailyLog copyWith({
    String? dateKey,
    List<String>? completedHabitIds,
    bool? manualDayTick,
  }) {
    return DailyLog(
      dateKey: dateKey ?? this.dateKey,
      completedHabitIds: completedHabitIds ?? this.completedHabitIds,
      manualDayTick: manualDayTick ?? this.manualDayTick,
    );
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'completedHabitIds': completedHabitIds,
        'manualDayTick': manualDayTick,
      };

  factory DailyLog.fromJson(Map<String, dynamic> json) {
    return DailyLog(
      dateKey: json['dateKey'] as String,
      completedHabitIds: List<String>.from((json['completedHabitIds'] as List?) ?? const []),
      manualDayTick: (json['manualDayTick'] as bool?) ?? false,
    );
  }
}
