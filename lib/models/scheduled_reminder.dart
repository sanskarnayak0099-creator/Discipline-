class ScheduledReminder {
  final String id;
  final String title;
  final String note;
  final DateTime scheduledAt;
  final bool isCompleted;

  const ScheduledReminder({
    required this.id,
    required this.title,
    this.note = '',
    required this.scheduledAt,
    this.isCompleted = false,
  });

  int get notificationId => (id.hashCode.abs() % 100000) + 200000;

  String get dateKey {
    final y = scheduledAt.year.toString().padLeft(4, '0');
    final m = scheduledAt.month.toString().padLeft(2, '0');
    final d = scheduledAt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  ScheduledReminder copyWith({
    String? id,
    String? title,
    String? note,
    DateTime? scheduledAt,
    bool? isCompleted,
  }) {
    return ScheduledReminder(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'note': note,
        'scheduledAt': scheduledAt.toIso8601String(),
        'isCompleted': isCompleted,
      };

  factory ScheduledReminder.fromJson(Map<String, dynamic> json) {
    return ScheduledReminder(
      id: json['id'] as String,
      title: json['title'] as String,
      note: (json['note'] as String?) ?? '',
      scheduledAt: DateTime.parse(json['scheduledAt'] as String),
      isCompleted: (json['isCompleted'] as bool?) ?? false,
    );
  }
}
