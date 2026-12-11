// import 'dart:convert';
// import 'dart:io';

// import '../models/task.dart';

// // What we get back when loading.
// class SavedData {
//   final List<Task> tasks;
//   final String? lastDate;
//   final Set<String> completedDays;

//   SavedData({
//     required this.tasks,
//     required this.lastDate,
//     required this.completedDays,
//   });
// }

// class TaskStorage {
//   // Any date as text, like "2026-11-30"
//   static String dateKey(DateTime date) {
//     final month = date.month.toString().padLeft(2, '0');
//     final day = date.day.toString().padLeft(2, '0');
//     return '${date.year}-$month-$day';
//   }

//   static String today() => dateKey(DateTime.now());

//   static Directory _folder() {
//     String base;
//     if (Platform.isWindows) {
//       base = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
//     } else if (Platform.isMacOS || Platform.isLinux) {
//       base = Platform.environment['HOME'] ?? Directory.systemTemp.path;
//     } else {
//       base = Directory.systemTemp.path;
//     }
//     return Directory('$base${Platform.pathSeparator}daily_tracker');
//   }

//   static File _file() {
//     return File('${_folder().path}${Platform.pathSeparator}tasks.json');
//   }

//   static Future<SavedData?> load() async {
//     try {
//       final file = _file();
//       print('LOAD: looking for ${file.path}');
//       if (!await file.exists()) {
//         print('LOAD: file does not exist');
//         return null;
//       }

//       final text = await file.readAsString();
//       final decoded = jsonDecode(text);

//       // Oldest format: just a list of tasks
//       if (decoded is List) {
//         final tasks = decoded.map((item) => Task.fromJson(item)).toList();
//         return SavedData(tasks: tasks, lastDate: null, completedDays: {});
//       }

//       final List<dynamic> rawTasks = decoded['tasks'];
//       final tasks = rawTasks.map((item) => Task.fromJson(item)).toList();

//       // Missing in older files, so it may be null
//       final List<dynamic> rawDays = decoded['completedDays'] ?? [];
//       final days = rawDays.map((d) => d as String).toSet();

//       print('LOAD: loaded ${tasks.length} tasks');
//       return SavedData(
//         tasks: tasks,
//         lastDate: decoded['lastDate'] as String?,
//         completedDays: days,
//       );
//     } catch (e) {
//       print('LOAD FAILED: $e');
//       return null;
//     }
//   }

//   static Future<void> save(List<Task> tasks, Set<String> completedDays) async {
//     try {
//       await _folder().create(recursive: true);
//       final data = {
//         'lastDate': today(),
//         'tasks': tasks.map((t) => t.toJson()).toList(),
//         'completedDays': completedDays.toList(),
//       };
//       await _file().writeAsString(jsonEncode(data));
//       print('SAVE: wrote ${tasks.length} tasks to ${_file().path}');
//     } catch (e) {
//       print('SAVE FAILED: $e');
//     }
//   }
// }