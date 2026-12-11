import 'package:flutter/material.dart';

import '../repositories/task_repository.dart';

class ThemeController extends ChangeNotifier {
  ThemeController(this._repository);

  final TaskRepository _repository;

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  // Read the saved choice (called once before the app starts).
  Future<void> load() async {
    final saved = await _repository.getThemeMode();
    _mode = ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.system,
    );
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    _mode = mode;
    notifyListeners(); // the app changes theme right away
    await _repository.setThemeMode(mode.name);
  }
}