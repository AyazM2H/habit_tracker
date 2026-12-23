import 'package:flutter/material.dart';
import 'package:habit_tracker/controller/habit_provider.dart';
import 'package:habit_tracker/controller/theme_provider.dart';
import 'package:habit_tracker/views/root_screen.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'models/habit.dart';
import 'models/habit_log.dart';
import 'services/notification_service.dart';
import 'dart:async';  

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  Hive.registerAdapter(HabitAdapter());
  Hive.registerAdapter(HabitLogAdapter());

  await Hive.openBox<Habit>('habits');
  await Hive.openBox<HabitLog>('habit_logs');

  await NotificationService().init();

  runApp(const MyApp());
   unawaited(NotificationService().init()); // was: await NotificationService().init();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HabitProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'Habit Tracker',
            themeMode: themeProvider.themeMode,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
              useMaterial3: true,
            ),
            darkTheme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                  seedColor: Colors.teal, brightness: Brightness.dark),
              useMaterial3: true,
            ),
            home: const RootScreen(),
          );
        },
      ),
    );
  }
}