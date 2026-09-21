import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/habit.dart';
import '../models/habit_log.dart';
import 'dart:convert';
import '../services/notification_service.dart';

class HabitProvider extends ChangeNotifier {
  final Box<Habit> _habitBox = Hive.box<Habit>('habits');
  final Box<HabitLog> _logBox = Hive.box<HabitLog>('habit_logs');
  final _uuid = const Uuid();

  List<Habit> get habits =>
      _habitBox.values.where((h) => !h.archived).toList();

  // ---------- Habit CRUD ----------

  Future<void> addHabit({
    required String name,
    required String icon,
    required int color,
    required String frequencyType,
    List<int> customDays = const [],
    int targetCount = 1,
    DateTime? reminderTime,
  }) async {
    final habit = Habit(
      id: _uuid.v4(),
      name: name,
      icon: icon,
      color: color,
      frequencyType: frequencyType,
      customDays: customDays,
      targetCount: targetCount,
      reminderTime: reminderTime,
      createdAt: DateTime.now(),
    );
    await _habitBox.add(habit);
    // Inside addHabit(), after saving the habit, add:
if (reminderTime != null) {
  await NotificationService().scheduleDailyReminder(
    habitId: habit.id,
    habitName: name,
    hour: reminderTime.hour,
    minute: reminderTime.minute,
  );
}
    notifyListeners();
  }

  Future<void> updateHabit(
    Habit habit, {
    required String name,
    required String icon,
    required int color,
    required String frequencyType,
    List<int> customDays = const [],
    int targetCount = 1,
    DateTime? reminderTime,
  }) async {
    habit.name = name;
    habit.icon = icon;
    habit.color = color;
    habit.frequencyType = frequencyType;
    habit.customDays = customDays;
    habit.targetCount = targetCount;
    habit.reminderTime = reminderTime;
    await habit.save();
    // Inside updateHabit(), after habit.save(), add:
if (reminderTime != null) {
  await NotificationService().scheduleDailyReminder(
    habitId: habit.id,
    habitName: name,
    hour: reminderTime.hour,
    minute: reminderTime.minute,
  );
} else {
  await NotificationService().cancelReminder(habit.id);
}
    notifyListeners();
  }

  Future<void> deleteHabit(Habit habit) async {
    // also remove its logs
    final logsToDelete = _logBox.values.where((l) => l.habitId == habit.id).toList();
    for (final log in logsToDelete) {
      await log.delete();
    }
    // Inside deleteHabit(), before habit.delete(), add:
await NotificationService().cancelReminder(habit.id);
    await habit.delete();
    notifyListeners();
  }

  Future<void> archiveHabit(Habit habit) async {
    habit.archived = true;
    await habit.save();
    notifyListeners();
  }

  // ---------- HabitLog: mark done / undo ----------

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  HabitLog? getLogForDate(String habitId, DateTime date) {
    final target = _dateOnly(date);
    try {
      return _logBox.values.firstWhere(
        (l) => l.habitId == habitId && _dateOnly(l.date) == target,
      );
    } catch (_) {
      return null;
    }
  }

  bool isDoneForDate(String habitId, DateTime date) {
    final log = getLogForDate(habitId, date);
    return log?.status == 'done';
  }

  int completedCountForDate(String habitId, DateTime date) {
    return getLogForDate(habitId, date)?.completedCount ?? 0;
  }

  /// Increments today's progress by 1 (or marks done if targetCount == 1).
  /// Toggles back off if already at/above target (tap again to undo).
  Future<void> toggleHabitToday(Habit habit) async {
    final today = _dateOnly(DateTime.now());
    var log = getLogForDate(habit.id, today);

    if (log == null) {
      log = HabitLog(
        id: _uuid.v4(),
        habitId: habit.id,
        date: today,
        completedCount: 0,
        status: 'missed',
      );
      await _logBox.add(log);
    }

    if (log.status == 'done') {
      // undo
      log.completedCount = 0;
      log.status = 'missed';
    } else {
      log.completedCount = habit.targetCount;
      log.status = 'done';
    }
    await log.save();
    notifyListeners();
  }

  /// For habits with targetCount > 1 — increments by one unit at a time.
  Future<void> incrementHabitToday(Habit habit) async {
    final today = _dateOnly(DateTime.now());
    var log = getLogForDate(habit.id, today);

    if (log == null) {
      log = HabitLog(
        id: _uuid.v4(),
        habitId: habit.id,
        date: today,
        completedCount: 0,
        status: 'missed',
      );
      await _logBox.add(log);
    }

    if (log.completedCount < habit.targetCount) {
      log.completedCount += 1;
    }
    log.status = log.completedCount >= habit.targetCount ? 'done' : 'missed';
    await log.save();
    notifyListeners();
  }

  // ---------- Streaks ----------

  int getCurrentStreak(String habitId) {
    int streak = 0;
    DateTime day = _dateOnly(DateTime.now());

    while (true) {
      final log = getLogForDate(habitId, day);
      if (log != null && log.status == 'done') {
        streak++;
        day = day.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  int getLongestStreak(String habitId) {
    final logs = _logBox.values
        .where((l) => l.habitId == habitId && l.status == 'done')
        .map((l) => _dateOnly(l.date))
        .toList()
      ..sort();

    if (logs.isEmpty) return 0;

    int longest = 1;
    int current = 1;
    for (int i = 1; i < logs.length; i++) {
      final diff = logs[i].difference(logs[i - 1]).inDays;
      if (diff == 1) {
        current++;
        longest = current > longest ? current : longest;
      } else if (diff > 1) {
        current = 1;
      }
    }
    return longest;
  }

  List<HabitLog> getLogsForHabit(String habitId) {
    return _logBox.values.where((l) => l.habitId == habitId).toList();
  }

  // Add inside HabitProvider class

  List<Habit> get archivedHabits =>
    _habitBox.values.where((h) => h.archived).toList();

  Future<void> restoreHabit(Habit habit) async {
    habit.archived = false;
    await habit.save();
    notifyListeners();
  }

// ... inside the HabitProvider class, add:

String exportToJson() {
  final data = {
    'habits': _habitBox.values.map((h) => h.toJson()).toList(),
    'habit_logs': _logBox.values.map((l) => l.toJson()).toList(),
    'exported_at': DateTime.now().toIso8601String(),
  };
  return const JsonEncoder.withIndent('  ').convert(data);
}

Future<void> importFromJson(String jsonString) async {
  final data = jsonDecode(jsonString) as Map<String, dynamic>;

  // Clear existing data first
  await _habitBox.clear();
  await _logBox.clear();

  final habitsJson = data['habits'] as List<dynamic>? ?? [];
  for (final h in habitsJson) {
    await _habitBox.add(Habit.fromJson(h as Map<String, dynamic>));
  }

  final logsJson = data['habit_logs'] as List<dynamic>? ?? [];
  for (final l in logsJson) {
    await _logBox.add(HabitLog.fromJson(l as Map<String, dynamic>));
  }

  notifyListeners();
}
}