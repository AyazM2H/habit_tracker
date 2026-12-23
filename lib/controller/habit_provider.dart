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

  List<Habit> get habits => _habitBox.values.where((h) => !h.archived).toList();

  List<Habit> get todaysHabits {
    final today = DateTime.now();
    return habits.where((h) => h.isScheduledOn(today)).toList();
  }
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
  await NotificationService().scheduleReminder(
  habitId: habit.id,
  habitName: name,
  hour: reminderTime.hour,
  minute: reminderTime.minute,
  weekdays: frequencyType == 'custom' ? customDays : const [],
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
  await NotificationService().scheduleReminder(
  habitId: habit.id,
  habitName: name,
  hour: reminderTime.hour,
  minute: reminderTime.minute,
  weekdays: frequencyType == 'custom' ? customDays : const [],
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
  // ---------- Streaks ----------
  Habit? _habitById(String id) {
    for (final h in _habitBox.values) {
      if (h.id == id) return h;
    }
    return null;
  }

  DateTime _addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

  DateTime _nextScheduledDay(Habit habit, DateTime after) {
    var d = _addDays(after, 1);
    for (int i = 0; i < 7 && !habit.isScheduledOn(d); i++) {
      d = _addDays(d, 1);
    }
    return d;
  }

  int getCurrentStreak(String habitId) {
    final habit = _habitById(habitId);
    if (habit == null) return 0;

    final today = _dateOnly(DateTime.now());
    final start = _dateOnly(habit.createdAt);
    var day = today;

    // A scheduled day that's still pending today doesn't break the streak.
    if (habit.isScheduledOn(today) && !isDoneForDate(habitId, today)) {
      day = _addDays(today, -1);
    }

    int streak = 0;
    while (!day.isBefore(start)) {
      if (habit.isScheduledOn(day)) {
        if (!isDoneForDate(habitId, day)) break;
        streak++;
      }
      day = _addDays(day, -1);
    }
    return streak;
  }

  int getLongestStreak(String habitId) {
    final habit = _habitById(habitId);
    if (habit == null) return 0;

    final dates = _logBox.values
        .where((l) => l.habitId == habitId && l.status == 'done')
        .map((l) => _dateOnly(l.date))
        .where(habit.isScheduledOn)
        .toSet()
        .toList()
      ..sort();

    if (dates.isEmpty) return 0;

    int longest = 1;
    int current = 1;
    for (int i = 1; i < dates.length; i++) {
      if (_nextScheduledDay(habit, dates[i - 1]) == dates[i]) {
        current++;
      } else {
        current = 1;
      }
      if (current > longest) longest = current;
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