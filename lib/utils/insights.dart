import '../models/history_task.dart';
import 'date_key.dart';

class DayStat {
  final DateTime date;
  final int done;
  final int total;

  const DayStat({required this.date, required this.done, required this.total});

  double get ratio => total == 0 ? 0 : done / total;
}

class Insights {
  final List<DayStat> last7; // oldest first, today last
  final double? weekRate; // 0.0 to 1.0, null when there is no data
  final int? bestWeekday; // 1 = Monday ... 7 = Sunday
  final double? bestWeekdayRate;
  final List<MapEntry<String, int>> mostSkipped;
  final int pastDays; // finished days that have saved tasks

  const Insights({
    required this.last7,
    required this.weekRate,
    required this.bestWeekday,
    required this.bestWeekdayRate,
    required this.mostSkipped,
    required this.pastDays,
  });

  factory Insights.from(Map<String, List<HistoryTask>> days, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = dateKey(today);

    // The last 7 days, including today
    final last7 = <DayStat>[];
    var weekDone = 0;
    var weekTotal = 0;
    for (var i = 6; i >= 0; i--) {
      final date = DateTime(today.year, today.month, today.day - i);
      final tasks = days[dateKey(date)] ?? const <HistoryTask>[];
      final done = tasks.where((t) => t.isCompleted).length;
      last7.add(DayStat(date: date, done: done, total: tasks.length));
      weekDone += done;
      weekTotal += tasks.length;
    }

    // Past days only (today is still in progress, so it would skew the results)
    final ratioSum = List<double>.filled(8, 0); // index 1..7 = weekday
    final dayCount = List<int>.filled(8, 0);
    final skipped = <String, int>{};
    var pastDays = 0;

    days.forEach((key, tasks) {
      if (key == todayKey || tasks.isEmpty) return;

      pastDays++;
      final date = DateTime.parse(key);
      final done = tasks.where((t) => t.isCompleted).length;
      ratioSum[date.weekday] += done / tasks.length;
      dayCount[date.weekday]++;

      for (final t in tasks) {
        if (!t.isCompleted) {
          skipped[t.title] = (skipped[t.title] ?? 0) + 1;
        }
      }
    });

    // Best weekday: needs at least 3 past days of data to mean anything
    int? bestWeekday;
    double? bestRate;
    if (pastDays >= 3) {
      for (var w = 1; w <= 7; w++) {
        if (dayCount[w] == 0) continue;
        final avg = ratioSum[w] / dayCount[w];
        if (bestRate == null || avg > bestRate) {
          bestRate = avg;
          bestWeekday = w;
        }
      }
      if (bestRate == 0) {
        bestRate = null;
        bestWeekday = null;
      }
    }

    final sorted = skipped.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Insights(
      last7: last7,
      weekRate: weekTotal == 0 ? null : weekDone / weekTotal,
      bestWeekday: bestWeekday,
      bestWeekdayRate: bestRate,
      mostSkipped: sorted.take(3).toList(),
      pastDays: pastDays,
    );
  }
}