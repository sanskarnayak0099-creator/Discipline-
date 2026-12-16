class Habit {
  final String id;
  final String title;
  final String iconKey;
  final int? reminderHour;
  final int? reminderMinute;
  final int focusMinutes;
  final DateTime createdAt;

  const Habit({
    required this.id,
    required this.title,
    required this.iconKey,
    this.reminderHour,
    this.reminderMinute,
    this.focusMinutes = 25,
    required this.createdAt,
  });

  bool get hasReminder => reminderHour != null && reminderMinute != null;

  int get notificationId => (id.hashCode.abs() % 100000) + 1000;

  String get formattedReminder {
    if (!hasReminder) return 'No reminder';
    final h = reminderHour!;
    final m = reminderMinute!;
    final period = h >= 12 ? 'PM' : 'AM';
    final displayHour = h % 12 == 0 ? 12 : h % 12;
    final displayMin = m.toString().padLeft(2, '0');
    return '$displayHour:$displayMin $period';
  }

  Habit copyWith({
    String? id,
    String? title,
    String? iconKey,
    int? reminderHour,
    int? reminderMinute,
    bool clearReminder = false,
    int? focusMinutes,
    DateTime? createdAt,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      iconKey: iconKey ?? this.iconKey,
      reminderHour: clearReminder ? null : (reminderHour ?? this.reminderHour),
      reminderMinute: clearReminder ? null : (reminderMinute ?? this.reminderMinute),
      focusMinutes: focusMinutes ?? this.focusMinutes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'iconKey': iconKey,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'focusMinutes': focusMinutes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Habit.fromJson(Map<String, dynamic> json) {
    return Habit(
      id: json['id'] as String,
      title: json['title'] as String,
      iconKey: (json['iconKey'] as String?) ?? 'running',
      reminderHour: json['reminderHour'] as int?,
      reminderMinute: json['reminderMinute'] as int?,
      focusMinutes: (json['focusMinutes'] as int?) ?? 25,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}
