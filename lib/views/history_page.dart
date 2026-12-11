import 'package:flutter/material.dart';

import '../models/history_task.dart';
import '../utils/date_key.dart';
import '../viewmodels/task_viewmodel.dart';

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

BoxDecoration _cardDecoration(BuildContext context) {
  return BoxDecoration(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(20),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.06),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.vm});

  final TaskViewModel vm;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late DateTime _month; // the first day of the month being shown

  Set<String> get _days => widget.vm.completedDays;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
    });
  }

  int get _daysInMonth => DateTime(_month.year, _month.month + 1, 0).day;

  int get _completedThisMonth {
    var count = 0;
    for (var day = 1; day <= _daysInMonth; day++) {
      final key = dateKey(DateTime(_month.year, _month.month, day));
      if (_days.contains(key)) count++;
    }
    return count;
  }

  DateTime _parse(String key) {
    final p = key.split('-');
    return DateTime.utc(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  int get _bestStreak {
    if (_days.isEmpty) return 0;

    final dates = _days.map(_parse).toList()..sort();
    var best = 1;
    var run = 1;
    for (var i = 1; i < dates.length; i++) {
      if (dates[i].difference(dates[i - 1]).inDays == 1) {
        run++;
      } else {
        run = 1;
      }
      if (run > best) best = run;
    }
    return best;
  }

  // Tapping a day opens a sheet with that day's tasks.
  void _onDayTap(DateTime date, {required bool isFuture}) {
    if (isFuture) return;

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DayDetails(
        vm: widget.vm,
        dayKey: dateKey(date),
        title: '${date.day} ${_monthNames[date.month - 1]} ${date.year}',
      ),
    );
  }

  Widget _dayCell(int day) {
    final scheme = Theme.of(context).colorScheme;
    final date = DateTime(_month.year, _month.month, day);
    final done = _days.contains(dateKey(date));
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final isFuture = date.isAfter(now);

    Color textColor = scheme.onSurface;
    if (done) {
      textColor = scheme.onPrimary;
    } else if (isFuture) {
      textColor = scheme.onSurface.withOpacity(0.3);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _onDayTap(date, isFuture: isFuture),
      child: Container(
        margin: const EdgeInsets.all(4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? scheme.primary : null,
          border: isToday ? Border.all(color: scheme.primary, width: 2) : null,
        ),
        child: Text(
          '$day',
          style: TextStyle(
            color: textColor,
            fontWeight: (isToday || done) ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) {
        final leadingBlanks =
            DateTime(_month.year, _month.month, 1).weekday - 1;

        return Scaffold(
          appBar: AppBar(title: const Text('History')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // The calendar card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: _cardDecoration(context),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left),
                            onPressed: () => _changeMonth(-1),
                          ),
                          Text(
                            '${_monthNames[_month.month - 1]} ${_month.year}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right),
                            onPressed: () => _changeMonth(1),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          for (final letter in _weekdays)
                            Expanded(
                              child: Center(
                                child: Text(
                                  letter,
                                  style: TextStyle(
                                    color: scheme.onSurface.withOpacity(0.5),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      GridView.count(
                        crossAxisCount: 7,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (var i = 0; i < leadingBlanks; i++)
                            const SizedBox(),
                          for (var day = 1; day <= _daysInMonth; day++)
                            _dayCell(day),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Filled circle = all tasks done. Tap a day to see its tasks.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurface.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 16),

                // Three small stat cards
                Row(
                  children: [
                    Expanded(
                      child: _Stat(
                        label: 'This month',
                        value: '$_completedThisMonth',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Stat(label: 'Best streak', value: '$_bestStreak'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Stat(label: 'All time', value: '${_days.length}'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// The sheet that slides up when you tap a day.
class _DayDetails extends StatefulWidget {
  const _DayDetails({
    required this.vm,
    required this.dayKey,
    required this.title,
  });

  final TaskViewModel vm;
  final String dayKey;
  final String title;

  @override
  State<_DayDetails> createState() => _DayDetailsState();
}

class _DayDetailsState extends State<_DayDetails> {
  late final Future<List<HistoryTask>> _future;

  @override
  void initState() {
    super.initState();
    // Load once, when the sheet opens.
    _future = widget.vm.loadDay(widget.dayKey);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final markedComplete = widget.vm.completedDays.contains(widget.dayKey);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: FutureBuilder<List<HistoryTask>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final items = snapshot.data ?? [];
            final doneCount = items.where((t) => t.isCompleted).length;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (items.isEmpty)
                  Text(
                    markedComplete
                        ? 'This day was completed, but its task list was saved before this feature existed.'
                        : 'No tasks were saved for this day.',
                    style: TextStyle(color: scheme.onSurface.withOpacity(0.6)),
                  )
                else ...[
                  Text(
                    '$doneCount of ${items.length} done',
                    style: TextStyle(color: scheme.onSurface.withOpacity(0.6)),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: doneCount / items.length,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final t in items)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              t.isCompleted
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: t.isCompleted
                                  ? scheme.primary
                                  : scheme.onSurface.withOpacity(0.35),
                            ),
                            title: Text(
                              t.title,
                              style: TextStyle(
                                decoration: t.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: t.isCompleted
                                    ? scheme.onSurface.withOpacity(0.5)
                                    : scheme.onSurface,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: _cardDecoration(context),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurface.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }
}