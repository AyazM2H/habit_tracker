import 'package:hive/hive.dart';

part 'habit_log.g.dart';

@HiveType(typeId: 1)
class HabitLog extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String habitId;

  @HiveField(2)
  DateTime date; // stored as date-only (year, month, day — no time)

  @HiveField(3)
  int completedCount;

  @HiveField(4)
  String status; // 'done', 'skipped', 'missed'

  HabitLog({
    required this.id,
    required this.habitId,
    required this.date,
    this.completedCount = 0,
    this.status = 'missed',
  });

  Map<String, dynamic> toJson() => {
      'id': id,
      'habitId': habitId,
      'date': date.toIso8601String(),
      'completedCount': completedCount,
      'status': status,
    };

factory HabitLog.fromJson(Map<String, dynamic> json) => HabitLog(
      id: json['id'],
      habitId: json['habitId'],
      date: DateTime.parse(json['date']),
      completedCount: json['completedCount'] ?? 0,
      status: json['status'] ?? 'missed',
    );
}