import 'package:flutter/material.dart';

import 'database/app_database.dart';
import 'repositories/drift_task_repository.dart';
import 'repositories/task_repository.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';
import 'views/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final repository = DriftTaskRepository(AppDatabase());

  // Load the saved light/dark choice before the first frame, so it doesn't flash.
  final themeController = ThemeController(repository);
  await themeController.load();

  runApp(MyApp(repository: repository, themeController: themeController));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.repository,
    required this.themeController,
  });

  final TaskRepository repository;
  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    // Rebuild the app when the user changes the theme in Settings.
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'Daily Tracker',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeController.mode,
          home: AppShell(
            repository: repository,
            themeController: themeController,
          ),
        );
      },
    );
  }
}