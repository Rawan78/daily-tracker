import 'package:flutter/material.dart';

import '../repositories/task_repository.dart';
import '../theme/theme_controller.dart';
import '../viewmodels/task_viewmodel.dart';
import 'home_page.dart';
import 'insights_page.dart';
import 'settings_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.repository,
    required this.themeController,
  });

  final TaskRepository repository;
  final ThemeController themeController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final TaskViewModel _vm; // shared by all three tabs
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _vm = TaskViewModel(widget.repository)..init();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps every tab alive, so switching tabs loses nothing.
      body: IndexedStack(
        index: _index,
        children: [
          HomePage(title: 'My Daily Tracker', vm: _vm),
          InsightsPage(vm: _vm),
          SettingsPage(vm: _vm, themeController: widget.themeController),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.checklist_rounded),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_rounded),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}