import '../database/app_database.dart';
import '../models/history_task.dart';
import '../models/task.dart';
import 'task_repository.dart';

class DriftTaskRepository implements TaskRepository {
  final AppDatabase _db;

  DriftTaskRepository(this._db);

  Task _toTask(TaskRow row) {
    return Task(id: row.id, title: row.title, isCompleted: row.isCompleted);
  }

  @override
  Stream<List<Task>> watchTasks() {
    return _db.watchTasks().map((rows) => rows.map(_toTask).toList());
  }

  @override
  Stream<Set<String>> watchCompletedDays() => _db.watchCompletedDays();

  @override
  Future<void> addTask(String title) => _db.addTask(title);

  @override
  Future<void> renameTask(int id, String title) => _db.renameTask(id, title);

  @override
  Future<void> setCompleted(int id, bool done) => _db.setCompleted(id, done);

  @override
  Future<void> deleteTask(int id) => _db.deleteTask(id);

  @override
  Future<void> restoreTask(Task task, int index) {
    return _db.restoreTask(
      TaskRow(
        id: task.id,
        title: task.title,
        isCompleted: task.isCompleted,
        sortOrder: 0, // the real position is set by restoreTask
      ),
      index,
    );
  }

  @override
  Future<void> reorderTasks(List<int> orderedIds) =>
      _db.reorderTasks(orderedIds);

  @override
  Future<void> uncheckAllTasks() => _db.uncheckAllTasks();

  @override
  Future<void> markDayCompleted(String day) => _db.markDayCompleted(day);

  @override
  Future<void> unmarkDay(String day) => _db.unmarkDay(day);

  @override
  Future<void> saveDaySnapshot(String day, List<Task> tasks) {
    final rows = <DaySnapshotsCompanion>[];
    for (var i = 0; i < tasks.length; i++) {
      rows.add(
        DaySnapshotsCompanion.insert(
          day: day,
          title: tasks[i].title,
          isCompleted: tasks[i].isCompleted,
          position: i,
        ),
      );
    }
    return _db.saveDaySnapshot(day, rows);
  }

  @override
  Future<List<HistoryTask>> getDaySnapshot(String day) async {
    final rows = await _db.getDaySnapshot(day);
    return rows
        .map((r) => HistoryTask(title: r.title, isCompleted: r.isCompleted))
        .toList();
  }

  @override
  Future<String?> getLastOpenedDate() => _db.getSetting('lastDate');

  @override
  Future<void> setLastOpenedDate(String date) =>
      _db.setSetting('lastDate', date);

    @override
  Future<Map<String, List<HistoryTask>>> getAllDaySnapshots() async {
    final rows = await _db.getAllSnapshots();
    final result = <String, List<HistoryTask>>{};
    for (final r in rows) {
      result
          .putIfAbsent(r.day, () => [])
          .add(HistoryTask(title: r.title, isCompleted: r.isCompleted));
    }
    return result;
  }

  @override
  Future<void> deleteAllData() => _db.deleteAllData();

  @override
  Future<String?> getThemeMode() => _db.getSetting('themeMode');

  @override
  Future<void> setThemeMode(String mode) => _db.setSetting('themeMode', mode);
}