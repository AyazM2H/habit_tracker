import 'package:flutter/material.dart';
import 'package:habit_tracker/controller/habit_provider.dart';
import 'package:provider/provider.dart';
import '../models/habit.dart';

class HabitFormScreen extends StatefulWidget {
  final Habit? existingHabit;

  const HabitFormScreen({super.key, this.existingHabit});

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  final _nameController = TextEditingController();

  String _selectedIcon = 'droplet';
  int _selectedColor = 0xFF1D9E75;
  String _frequencyType = 'daily';
  List<int> _customDays = [];
  int _targetCount = 1;
  TimeOfDay? _reminderTime;

  final List<String> _iconOptions = ['droplet', 'book', 'run', 'moon', 'brain'];
  final List<int> _colorOptions = [0xFF1D9E75, 0xFF7F77DD, 0xFFD85A30, 0xFFD4537E, 0xFF378ADD];
  final List<String> _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  bool get _isEditing => widget.existingHabit != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final h = widget.existingHabit!;
      _nameController.text = h.name;
      _selectedIcon = h.icon;
      _selectedColor = h.color;
      _frequencyType = h.frequencyType;
      _customDays = List.from(h.customDays);
      _targetCount = h.targetCount;
      if (h.reminderTime != null) {
        _reminderTime = TimeOfDay.fromDateTime(h.reminderTime!);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _saveHabit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a habit name')),
      );
      return;
    }

    final provider = context.read<HabitProvider>();
    DateTime? reminderDateTime;
    if (_reminderTime != null) {
      final now = DateTime.now();
      reminderDateTime =
          DateTime(now.year, now.month, now.day, _reminderTime!.hour, _reminderTime!.minute);
    }

    if (_isEditing) {
      await provider.updateHabit(
        widget.existingHabit!,
        name: name,
        icon: _selectedIcon,
        color: _selectedColor,
        frequencyType: _frequencyType,
        customDays: _customDays,
        targetCount: _targetCount,
        reminderTime: reminderDateTime,
      );
    } else {
      await provider.addHabit(
        name: name,
        icon: _selectedIcon,
        color: _selectedColor,
        frequencyType: _frequencyType,
        customDays: _customDays,
        targetCount: _targetCount,
        reminderTime: reminderDateTime,
      );
    }

    if (mounted) Navigator.pop(context);
  }

  void _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() => _reminderTime = picked);
    }
  }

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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
        title: Text(_isEditing ? 'Edit habit' : 'New habit'),
        actions: [TextButton(onPressed: _saveHabit, child: const Text('Save'))],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 6),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'e.g. Drink water',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            Text('Icon', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            Row(
              children: _iconOptions.map((icon) {
                final selected = _selectedIcon == icon;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedIcon = icon),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Color(_selectedColor).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: selected ? Border.all(color: Color(_selectedColor), width: 2) : null,
                      ),
                      child: Icon(_iconFor(icon), color: Color(_selectedColor)),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            Text('Color', style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            Row(
              children: _colorOptions.map((color) {
                final selected = _selectedColor == color;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedColor = color),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Color(color),
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(color: theme.colorScheme.onSurface, width: 2)
                            : null,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            Text('Frequency',
                style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildFrequencyChip('daily', 'Daily'),
                const SizedBox(width: 8),
                _buildFrequencyChip('weekly', 'Weekly'),
                const SizedBox(width: 8),
                _buildFrequencyChip('custom', 'Custom'),
              ],
            ),

            if (_frequencyType == 'custom') ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: List.generate(7, (i) {
                  final dayNum = i + 1;
                  final selected = _customDays.contains(dayNum);
                  return FilterChip(
                    label: Text(_dayLabels[i]),
                    selected: selected,
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _customDays.add(dayNum);
                        } else {
                          _customDays.remove(dayNum);
                        }
                      });
                    },
                  );
                }),
              ),
            ],
            const SizedBox(height: 20),

            Text('Target per day',
                style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: _targetCount.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    label: '$_targetCount',
                    onChanged: (val) => setState(() => _targetCount = val.round()),
                  ),
                ),
                SizedBox(width: 24, child: Text('$_targetCount')),
              ],
            ),
            const SizedBox(height: 12),

            Material(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: const Text('Reminder'),
                trailing: Text(_reminderTime != null ? _reminderTime!.format(context) : 'Off'),
                onTap: _pickReminderTime,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFrequencyChip(String value, String label) {
    final selected = _frequencyType == value;
    return Expanded(
      child: ChoiceChip(
        label: Center(child: Text(label)),
        selected: selected,
        onSelected: (_) => setState(() => _frequencyType = value),
      ),
    );
  }
}