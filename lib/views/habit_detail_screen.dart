import 'package:flutter/material.dart';
import 'package:habit_tracker/controller/habit_provider.dart';
import 'package:provider/provider.dart';
import '../models/habit.dart';
import 'habit_form_screen.dart';

class HabitDetailScreen extends StatelessWidget {
  final Habit habit;

  const HabitDetailScreen({super.key, required this.habit});

  IconData _iconFor(String name) {
    switch (name) {
      case 'droplet':
        return Icons.water_drop_outlined;
      case 'book':
        return Icons.menu_book_outlined;
      case 'run':
        return Icons.directions_run;
      case 'moon':
        return Icons.dark_mode_outlined;
      case 'brain':
        return Icons.psychology_outlined;
      default:
        return Icons.check_circle_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final theme = Theme.of(context);
    final color = Color(habit.color);
    final currentStreak = provider.getCurrentStreak(habit.id);
    final longestStreak = provider.getLongestStreak(habit.id);

    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    final leadingBlanks = firstDayOfMonth.weekday - 1;

    int completedThisMonth = 0;
    int scheduledSoFar = 0;
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(now.year, now.month, day);
      if (date.isAfter(now)) break;
      if (!habit.isScheduledOn(date)) continue;
      scheduledSoFar++;
      if (provider.isDoneForDate(habit.id, date)) completedThisMonth++;
    }
    final completionPct = scheduledSoFar == 0
        ? 0
        : ((completedThisMonth / scheduledSoFar) * 100).round();

    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => HabitFormScreen(existingHabit: habit)),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete habit?'),
                  content: Text('This will remove "${habit.name}" and all its history.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                  ],
                ),
              );
              if (confirm == true) {
                await context.read<HabitProvider>().deleteHabit(habit);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_iconFor(habit.icon), color: color, size: 24),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      '${habit.frequencyType[0].toUpperCase()}${habit.frequencyType.substring(1)} · ${habit.targetCount} ${habit.targetCount > 1 ? "times" : "time"}',
                      style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(child: _StatBox(label: 'Current streak', value: '$currentStreak 🔥')),
                const SizedBox(width: 10),
                Expanded(child: _StatBox(label: 'Longest streak', value: '$longestStreak')),
              ],
            ),
            const SizedBox(height: 20),

            Text(monthNames[now.month - 1],
                style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 10),

            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              children: [
                for (int i = 0; i < leadingBlanks; i++)
                  Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                for (int day = 1; day <= daysInMonth; day++)
                  Builder(builder: (_) {
                    final date = DateTime(now.year, now.month, day);
                    final isFuture = date.isAfter(now);
                    final done = !isFuture && provider.isDoneForDate(habit.id, date);
                    return Container(
                      decoration: BoxDecoration(
                        color: isFuture
                            ? theme.colorScheme.surfaceContainerHighest
                            : (done ? color : theme.colorScheme.surfaceContainerHigh),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
              ],
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('This month',
                      style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurface)),
                  Text(
                    '$completionPct% completed',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;

  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}