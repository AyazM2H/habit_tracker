import 'package:flutter/material.dart';
import 'package:habit_tracker/controller/habit_provider.dart';
import 'package:provider/provider.dart';

class ArchivedHabitsScreen extends StatelessWidget {
  const ArchivedHabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();
    final theme = Theme.of(context);
    final archived = provider.archivedHabits;

    return Scaffold(
      appBar: AppBar(title: const Text('Archived habits')),
      body: archived.isEmpty
          ? Center(
              child: Text('No archived habits', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: archived.length,
              itemBuilder: (context, index) {
                final habit = archived[index];
                return ListTile(
                  title: Text(habit.name),
                  trailing: TextButton(
                    onPressed: () => provider.restoreHabit(habit),
                    child: const Text('Restore'),
                  ),
                );
              },
            ),
    );
  }
}