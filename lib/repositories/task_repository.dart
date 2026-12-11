import '../models/history_task.dart';
import '../models/task.dart';

abstract class TaskRepository {
  Stream<List<Task>> watchTasks();
  Stream<Set<String>> watchCompletedDays();

  Future<void> addTask(String title);
  Future<void> renameTask(int id, String title);
  Future<void> setCompleted(int id, bool done);
  Future<void> deleteTask(int id);
  Future<void> restoreTask(Task task, int index); // changed: takes the position
  Future<void> reorderTasks(List<int> orderedIds); // new
  Future<void> uncheckAllTasks();

  Future<void> markDayCompleted(String day);
  Future<void> unmarkDay(String day);

  // new: History
  Future<void> saveDaySnapshot(String day, List<Task> tasks);
  Future<List<HistoryTask>> getDaySnapshot(String day);

  Future<String?> getLastOpenedDate();
  Future<void> setLastOpenedDate(String date);

    // Insights, reset and theme
  Future<Map<String, List<HistoryTask>>> getAllDaySnapshots();
  Future<void> deleteAllData();
  Future<String?> getThemeMode();
  Future<void> setThemeMode(String mode);
}