import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

@DataClassName('TaskRow')
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();

  // NEW (version 2): position in the list. Smaller number = higher up.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class CompletedDays extends Table {
  TextColumn get day => text()(); // "2026-12-05"

  @override
  Set<Column> get primaryKey => {day};
}

class AppSettings extends Table {
  TextColumn get settingKey => text()();
  TextColumn get settingValue => text()();

  @override
  Set<Column> get primaryKey => {settingKey};
}

// NEW (version 2): a copy of the task list for each day, for the History screen.
class DaySnapshots extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get day => text()();
  TextColumn get title => text()();
  BoolColumn get isCompleted => boolean()();
  IntColumn get position => integer()();
}

@DriftDatabase(tables: [Tasks, CompletedDays, AppSettings, DaySnapshots])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2; // was 1

  // A migration upgrades an existing database without losing its data.
  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(tasks, tasks.sortOrder);
            await m.createTable(daySnapshots);
            // Keep the current order: each old task gets sortOrder = its id.
            await customStatement('UPDATE tasks SET sort_order = id');
          }
        },
      );

  // ---------- Tasks ----------

  Stream<List<TaskRow>> watchTasks() {
    return (select(tasks)
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  // New tasks go to the end of the list.
  Future<int> addTask(String title) async {
    final maxOrder = tasks.sortOrder.max();
    final row = await (selectOnly(tasks)..addColumns([maxOrder])).getSingle();
    final next = (row.read(maxOrder) ?? 0) + 1;

    return into(tasks).insert(
      TasksCompanion.insert(title: title, sortOrder: Value(next)),
    );
  }

  Future<void> renameTask(int id, String title) {
    return (update(tasks)..where((t) => t.id.equals(id)))
        .write(TasksCompanion(title: Value(title)));
  }

  Future<void> setCompleted(int id, bool done) {
    return (update(tasks)..where((t) => t.id.equals(id)))
        .write(TasksCompanion(isCompleted: Value(done)));
  }

  Future<void> deleteTask(int id) {
    return (delete(tasks)..where((t) => t.id.equals(id))).go();
  }

  // Undo: put the row back, then place it at its old position in the list.
  Future<void> restoreTask(TaskRow task, int index) {
    return transaction(() async {
      await into(tasks).insert(task);

      final rows = await (select(tasks)
            ..orderBy([
              (t) => OrderingTerm.asc(t.sortOrder),
              (t) => OrderingTerm.asc(t.id),
            ]))
          .get();
      final ids = rows.map((r) => r.id).toList();

      ids.remove(task.id);
      final position = index < 0 ? 0 : (index > ids.length ? ids.length : index);
      ids.insert(position, task.id);

      await reorderTasks(ids);
    });
  }

  // Save a new order: the task at position i gets sortOrder = i.
  Future<void> reorderTasks(List<int> orderedIds) {
    return transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (update(tasks)..where((t) => t.id.equals(orderedIds[i])))
            .write(TasksCompanion(sortOrder: Value(i)));
      }
    });
  }

  Future<void> uncheckAllTasks() {
    return update(tasks).write(const TasksCompanion(isCompleted: Value(false)));
  }

  // ---------- Completed days (streak) ----------

  Stream<Set<String>> watchCompletedDays() {
    return select(completedDays)
        .watch()
        .map((rows) => rows.map((r) => r.day).toSet());
  }

  Future<void> markDayCompleted(String day) {
    return into(completedDays)
        .insertOnConflictUpdate(CompletedDaysCompanion.insert(day: day));
  }

  Future<void> unmarkDay(String day) {
    return (delete(completedDays)..where((d) => d.day.equals(day))).go();
  }

  // ---------- Day snapshots (History) ----------

  // Replace the saved task list of one day.
  Future<void> saveDaySnapshot(String day, List<DaySnapshotsCompanion> rows) {
    return transaction(() async {
      await (delete(daySnapshots)..where((s) => s.day.equals(day))).go();
      for (final row in rows) {
        await into(daySnapshots).insert(row);
      }
    });
  }

  Future<List<DaySnapshot>> getDaySnapshot(String day) {
    return (select(daySnapshots)
          ..where((s) => s.day.equals(day))
          ..orderBy([(s) => OrderingTerm.asc(s.position)]))
        .get();
  }

    // ---------- Insights and reset ----------

  Future<List<DaySnapshot>> getAllSnapshots() {
    return (select(daySnapshots)
          ..orderBy([
            (s) => OrderingTerm.asc(s.day),
            (s) => OrderingTerm.asc(s.position),
          ]))
        .get();
  }

  Future<void> deleteAllData() {
    return transaction(() async {
      await delete(tasks).go();
      await delete(completedDays).go();
      await delete(daySnapshots).go();
    });
  }

  // ---------- Settings ----------

  Future<String?> getSetting(String key) async {
    final row = await (select(appSettings)
          ..where((s) => s.settingKey.equals(key)))
        .getSingleOrNull();
    return row?.settingValue;
  }

  Future<void> setSetting(String key, String value) {
    return into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(settingKey: key, settingValue: value),
    );
  }
}

// Opens (or creates) the database file in the app's documents folder.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final folder = await getApplicationDocumentsDirectory();
    final file = File(p.join(folder.path, 'daily_tracker.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}