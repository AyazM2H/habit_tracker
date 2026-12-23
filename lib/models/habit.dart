import 'package:hive/hive.dart';

part 'habit.g.dart';

@HiveType(typeId: 0)
class Habit extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String icon;

  @HiveField(3)
  int color;

  @HiveField(4)
  String frequencyType; // 'daily', 'weekly', 'custom'

  @HiveField(5)
  List<int> customDays; // 1=Mon ... 7=Sun

  @HiveField(6)
  int targetCount;

  @HiveField(7)
  DateTime? reminderTime;

  @HiveField(8)
  DateTime createdAt;

  @HiveField(9)
  bool archived;

  bool isScheduledOn(DateTime date) {
  if (frequencyType == 'custom') return customDays.contains(date.weekday);
  return true; // daily (and any legacy 'weekly' habits)
  }

  Habit({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.frequencyType,
    this.customDays = const [],
    this.targetCount = 1,
    this.reminderTime,
    required this.createdAt,
    this.archived = false,
  });

  Map<String, dynamic> toJson() => {
      'id': id,
      'name': name,
      'icon': icon,
      'color': color,
      'frequencyType': frequencyType,
      'customDays': customDays,
      'targetCount': targetCount,
      'reminderTime': reminderTime?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'archived': archived,
    };

factory Habit.fromJson(Map<String, dynamic> json) => Habit(
      id: json['id'],
      name: json['name'],
      icon: json['icon'],
      color: json['color'],
      frequencyType: json['frequencyType'],
      customDays: List<int>.from(json['customDays'] ?? []),
      targetCount: json['targetCount'] ?? 1,
      reminderTime:
          json['reminderTime'] != null ? DateTime.parse(json['reminderTime']) : null,
      createdAt: DateTime.parse(json['createdAt']),
      archived: json['archived'] ?? false,
    );
}