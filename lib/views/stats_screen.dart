import 'package:flutter/material.dart';
import 'package:habit_tracker/controller/habit_provider.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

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
    final habits = provider.habits;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last7Days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));

    final dailyCompletions = last7Days.map((day) {
      return habits.where((h) => provider.isDoneForDate(h.id, day)).length;
    }).toList();

    final maxY = habits.isEmpty ? 1.0 : habits.length.toDouble();

    double avgCompletion = 0;
    if (habits.isNotEmpty) {
      final totalPossible = last7Days.fold<int>(
        0,
        (sum, day) => sum + habits.where((h) => h.isScheduledOn(day)).length,
      );
      final totalDone = dailyCompletions.fold<int>(0, (a, b) => a + b);
      avgCompletion = totalPossible == 0
          ? 0
          : (totalDone / totalPossible) * 100;
    }
    
    final sortedByStreak = [...habits]
      ..sort((a, b) => provider.getLongestStreak(b.id).compareTo(provider.getLongestStreak(a.id)));

    const dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final labels = last7Days.map((d) => dayLabels[d.weekday - 1]).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: habits.isEmpty
          ? Center(
              child: Text(
                'Add some habits to see stats here',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: _StatBox(label: 'Total habits', value: '${habits.length}')),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _StatBox(
                              label: 'Avg completion', value: '${avgCompletion.round()}%')),
                    ],
                  ),
                  const SizedBox(height: 20),

                  Text('This week',
                      style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 10),

                  SizedBox(
                    height: 140,
                    child: BarChart(
                      BarChartData(
                        maxY: maxY,
                        alignment: BarChartAlignment.spaceAround,
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 || index >= labels.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    labels[index],
                                    style:
                                        TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(7, (i) {
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: dailyCompletions[i].toDouble(),
                                color: theme.colorScheme.primary,
                                width: 18,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text('Best streaks',
                      style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 8),

                  Expanded(
                    child: ListView.separated(
                      itemCount: sortedByStreak.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final habit = sortedByStreak[index];
                        final streak = provider.getLongestStreak(habit.id);
                        final color = Color(habit.color);

                        return Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Icon(_iconFor(habit.icon), color: color, size: 16),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  habit.name,
                                  style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurface),
                                ),
                              ),
                              Text('$streak days',
                                  style:
                                      TextStyle(fontSize: 13, color: theme.colorScheme.onSurfaceVariant)),
                            ],
                          ),
                        );
                      },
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