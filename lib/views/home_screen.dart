import 'package:flutter/material.dart';
import 'package:habit_tracker/controller/habit_provider.dart';
import 'package:habit_tracker/services/notification_service.dart';
import 'package:habit_tracker/views/habit_detail_screen.dart';
import 'package:provider/provider.dart';
import '../models/habit.dart';
import 'habit_form_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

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

  String _todayLabel() {
    final now = DateTime.now();
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${weekdays[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final theme = Theme.of(context);
    final habits = provider.todaysHabits;   // was provider.habits
    final today = DateTime.now();

    final doneToday = habits.where((h) => provider.isDoneForDate(h.id, today)).length;
    final bestStreak = habits.isEmpty
        ? 0
        : habits.map((h) => provider.getLongestStreak(h.id)).reduce((a, b) => a > b ? a : b);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _todayLabel(),
                        style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurfaceVariant),
                      ),
                      Text(
                        'Your habits',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),

                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () {},
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(child: _StatCard(label: 'Today', value: '$doneToday/${habits.length}')),
                  const SizedBox(width: 10),
                  Expanded(child: _StatCard(label: 'Best streak', value: '$bestStreak 🔥')),
                ],
              ),
              const SizedBox(height: 20),

              Text(
                "Today's list",
                style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),

              Expanded(
                child: habits.isEmpty
                    ? Center(
                        child: Text(
                          'No habits yet — tap + to add one',
                          style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      )
                    : ListView.separated(
                        itemCount: habits.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final habit = habits[index];
                          final done = provider.isDoneForDate(habit.id, today);
                          final completedCount = provider.completedCountForDate(habit.id, today);
                          final streak = provider.getCurrentStreak(habit.id);

                          return Dismissible(
                            key: ValueKey(habit.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade400,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.archive_outlined, color: Colors.white),
                            ),
                            confirmDismiss: (direction) async {
                              return await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Archive habit?'),
                                  content: Text(
                                      '"${habit.name}" will be hidden from your list. You can restore it anytime from Settings.'),
                                  actions: [
                                    TextButton(
                                        onPressed: () => Navigator.pop(ctx, false),
                                        child: const Text('Cancel')),
                                    TextButton(
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: const Text('Archive')),
                                  ],
                                ),
                              );
                            },
                            onDismissed: (direction) {
                              provider.archiveHabit(habit);
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                final messenger = ScaffoldMessenger.of(context);
                                messenger.clearSnackBars();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text('"${habit.name}" archived'),
                                    duration: const Duration(seconds: 3),
                                    action: SnackBarAction(
                                      label: 'Undo',
                                      onPressed: () => provider.restoreHabit(habit),
                                    ),
                                  ),
                                );
                                Future.delayed(const Duration(seconds: 3), () {
                                  messenger.hideCurrentSnackBar();
                                });
                              });
                            },
                            child: _HabitTile(
                              habit: habit,
                              done: done,
                              completedCount: completedCount,
                              streak: streak,
                              icon: _iconFor(habit.icon),
                              onTap: () {
                                if (habit.targetCount > 1) {
                                  provider.incrementHabitToday(habit);
                                } else {
                                  provider.toggleHabitToday(habit);
                                }
                              },
                              onLongPress: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => HabitDetailScreen(habit: habit)),
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const HabitFormScreen()));
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;

  const _StatCard({required this.label, required this.value});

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

class _HabitTile extends StatelessWidget {
  final Habit habit;
  final bool done;
  final int completedCount;
  final int streak;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _HabitTile({
    required this.habit,
    required this.done,
    required this.completedCount,
    required this.streak,
    required this.icon,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(habit.color);

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    habit.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    habit.targetCount > 1
                        ? '$completedCount/${habit.targetCount}'
                        : (streak > 0 ? 'Streak: $streak days' : 'Not done yet'),
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(
              done ? Icons.check_circle : Icons.circle_outlined,
              color: done ? Colors.green : theme.colorScheme.outline,
              size: 26,
            ),
          ],
        ),
      ),
    );
  }
}