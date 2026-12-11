import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/history_task.dart';
import '../models/task.dart';
import '../repositories/task_repository.dart';
import '../utils/date_key.dart';

class TaskViewModel extends ChangeNotifier {
  TaskViewModel(this._repository);

  final TaskRepository _repository;

  StreamSubscription<List<Task>>? _tasksSub;
  StreamSubscription<Set<String>>? _daysSub;
  bool _disposed = false;

  List<Task> _tasks = [];
  Set<String> _completedDays = {};
  bool _isLoaded = false;

  // ---------- State the View reads ----------

  List<Task> get tasks => _tasks;
  bool get isLoaded => _isLoaded;
  Set<String> get completedDays => _completedDays;
  int get completedCount => _tasks.where((t) => t.isCompleted).length;

  int get streak {
    var day = DateTime.now();
    if (!_completedDays.contains(dateKey(day))) {
      day = DateTime(day.year, day.month, day.day - 1);
    }

    var count = 0;
    while (_completedDays.contains(dateKey(day))) {
      count++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return count;
  }

  // ---------- Setup ----------

  Future<void> init() async {
    final today = dateKey(DateTime.now());
    final lastDate = await _repository.getLastOpenedDate();
    if (lastDate != today) {
      await _repository.uncheckAllTasks();
      await _repository.setLastOpenedDate(today);
    }
    if (_disposed) return;

    _tasksSub = _repository.watchTasks().listen((list) {
      _tasks = list;
      _isLoaded = true;
      notifyListeners();
      _syncToday(list);
    });

    _daysSub = _repository.watchCompletedDays().listen((days) {
      _completedDays = days;
      notifyListeners();
    });
  }

  // ---------- Actions the View calls ----------

  bool saveTask(String rawTitle, {Task? editing}) {
    final title = rawTitle.trim();
    if (title.isEmpty) return false;

    if (editing == null) {
      _repository.addTask(title);
    } else {
      _repository.renameTask(editing.id, title);
    }
    return true;
  }

  void toggleTask(Task task) {
    _repository.setCompleted(task.id, !task.isCompleted);
  }

  // Returns the position the task had, so Undo can put it back there.
  int deleteTask(Task task) {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    _tasks = _tasks.where((t) => t.id != task.id).toList();
    notifyListeners();
    _repository.deleteTask(task.id);
    return index;
  }

  void restoreTask(Task task, int index) {
    _repository.restoreTask(task, index);
  }

  // Called by the drag-and-drop list.
  void reorder(int oldIndex, int newIndex) {
    // Flutter reports newIndex as if the dragged item was still in its old spot.
    if (newIndex > oldIndex) newIndex -= 1;

    final list = List<Task>.of(_tasks);
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);

    _tasks = list; // update the screen immediately, without waiting for the database
    notifyListeners();
    _repository.reorderTasks(list.map((t) => t.id).toList());
  }

  // The saved task list of one past day, for the History screen.
  Future<List<HistoryTask>> loadDay(String dayKey) {
    return _repository.getDaySnapshot(dayKey);
  }

    // Every saved day, for the Insights screen.
  Future<Map<String, List<HistoryTask>>> loadAllDays() {
    return _repository.getAllDaySnapshots();
  }

  // Used by Settings: delete tasks, history and streak.
  Future<void> resetAllData() => _repository.deleteAllData();

  // ---------- Private ----------

  // Runs every time the tasks change.
  Future<void> _syncToday(List<Task> list) async {
    final todayKey = dateKey(DateTime.now());
    final allDone = list.isNotEmpty && list.every((t) => t.isCompleted);

    if (allDone) {
      await _repository.markDayCompleted(todayKey);
    } else {
      await _repository.unmarkDay(todayKey);
    }

    // Keep today's copy for History up to date. Past days stay as they were.
    await _repository.saveDaySnapshot(todayKey, list);

        // Keep today's copy for History up to date. Past days stay as they were.
    await _repository.saveDaySnapshot(todayKey, list);
    if (!_disposed) notifyListeners(); // <- new
  
  }

  @override
  void dispose() {
    _disposed = true;
    _tasksSub?.cancel();
    _daysSub?.cancel();
    super.dispose();
  }
}