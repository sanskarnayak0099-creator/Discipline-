class MainGoal {
  final String title;
  final DateTime? targetDate;

  const MainGoal({
    required this.title,
    this.targetDate,
  });

  int? get daysLeft {
    if (targetDate == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(targetDate!.year, targetDate!.month, targetDate!.day);
    return target.difference(today).inDays;
  }

  MainGoal copyWith({
    String? title,
    DateTime? targetDate,
    bool clearTargetDate = false,
  }) {
    return MainGoal(
      title: title ?? this.title,
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'targetDate': targetDate?.toIso8601String(),
      };

  factory MainGoal.fromJson(Map<String, dynamic> json) {
    return MainGoal(
      title: (json['title'] as String?) ?? 'STAY DISCIPLINED',
      targetDate: json['targetDate'] != null
          ? DateTime.tryParse(json['targetDate'] as String)
          : null,
    );
  }
}
