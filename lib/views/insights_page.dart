import 'package:flutter/material.dart';

import '../utils/insights.dart';
import '../viewmodels/task_viewmodel.dart';
import '../widgets/app_card.dart';

const _weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _weekdayPlural = [
  'Mondays', 'Tuesdays', 'Wednesdays', 'Thursdays',
  'Fridays', 'Saturdays', 'Sundays',
];

class InsightsPage extends StatefulWidget {
  const InsightsPage({super.key, required this.vm});

  final TaskViewModel vm;

  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> {
  late Future<Insights> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
    // Recalculate whenever tasks change (the tab stays alive in the background).
    widget.vm.addListener(_reload);
  }

  @override
  void dispose() {
    widget.vm.removeListener(_reload);
    super.dispose();
  }

  Future<Insights> _load() async {
    final days = await widget.vm.loadAllDays();
    return Insights.from(days, DateTime.now());
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: FutureBuilder<Insights>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Could not load insights.\n${snapshot.error}'));
          }
          // While reloading, keep showing the previous data (no flicker).
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _WeekRateCard(data: data),
              const SizedBox(height: 12),
              _BarChartCard(data: data),
              const SizedBox(height: 12),
              _BestDayCard(data: data),
              const SizedBox(height: 12),
              _SkippedCard(data: data),
            ],
          );
        },
      ),
    );
  }
}

// ---------- Card 1: completion rate this week ----------

class _WeekRateCard extends StatelessWidget {
  const _WeekRateCard({required this.data});

  final Insights data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rate = data.weekRate;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This week',
            style: TextStyle(color: scheme.onSurface.withOpacity(0.6)),
          ),
          const SizedBox(height: 4),
          Text(
            rate == null ? '--' : '${(rate * 100).round()}%',
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              color: scheme.primary,
            ),
          ),
          Text(
            rate == null
                ? 'No tasks saved in the last 7 days yet.'
                : 'of your tasks were completed in the last 7 days',
            style: TextStyle(color: scheme.onSurface.withOpacity(0.6)),
          ),
          if (rate != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: rate, minHeight: 8),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------- Card 2: bar chart of the last 7 days ----------

class _BarChartCard extends StatelessWidget {
  const _BarChartCard({required this.data});

  final Insights data;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Last 7 days',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 170,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < data.last7.length; i++)
                  Expanded(
                    child: _Bar(
                      day: data.last7[i],
                      isToday: i == data.last7.length - 1,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.day, required this.isToday});

  final DayStat day;
  final bool isToday;

  static const double _maxBarHeight = 110;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasData = day.total > 0;

    // The bar height shows the share of tasks done that day.
    final raw = day.ratio * _maxBarHeight;
    final height = hasData ? (raw < 6 ? 6.0 : raw) : 6.0;

    Color color;
    if (!hasData) {
      color = scheme.onSurface.withOpacity(0.12);
    } else if (day.ratio == 1) {
      color = scheme.primary;
    } else {
      color = scheme.primary.withOpacity(0.45);
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          hasData ? '${day.done}/${day.total}' : '-',
          style: TextStyle(
            fontSize: 11,
            color: scheme.onSurface.withOpacity(0.6),
          ),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          height: height,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _weekdayShort[day.date.weekday - 1],
          style: TextStyle(
            fontSize: 11,
            fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
            color: isToday ? scheme.primary : scheme.onSurface.withOpacity(0.6),
          ),
        ),
      ],
    );
  }
}

// ---------- Card 3: best day of the week ----------

class _BestDayCard extends StatelessWidget {
  const _BestDayCard({required this.data});

  final Insights data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final weekday = data.bestWeekday;
    final rate = data.bestWeekdayRate;

    return AppCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.primary.withOpacity(0.12),
            ),
            child: Icon(Icons.emoji_events_rounded, color: scheme.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Best day',
                  style: TextStyle(color: scheme.onSurface.withOpacity(0.6)),
                ),
                const SizedBox(height: 2),
                Text(
                  weekday == null
                      ? 'Not enough data yet'
                      : "You're strongest on ${_weekdayPlural[weekday - 1]}",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (rate != null)
                  Text(
                    '${(rate * 100).round()}% of tasks done on average',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurface.withOpacity(0.6),
                    ),
                  )
                else
                  Text(
                    'Use the app for a few days to see this.',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurface.withOpacity(0.6),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Card 4: most skipped tasks ----------

class _SkippedCard extends StatelessWidget {
  const _SkippedCard({required this.data});

  final Insights data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget body;
    if (data.pastDays == 0) {
      body = Text(
        'Not enough data yet.',
        style: TextStyle(color: scheme.onSurface.withOpacity(0.6)),
      );
    } else if (data.mostSkipped.isEmpty) {
      body = Text(
        'Nothing skipped. Great consistency!',
        style: TextStyle(color: scheme.onSurface.withOpacity(0.6)),
      );
    } else {
      body = Column(
        children: [
          for (var i = 0; i < data.mostSkipped.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: scheme.primary.withOpacity(0.12),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      data.mostSkipped[i].key,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    'skipped ${data.mostSkipped[i].value}x',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Most skipped tasks',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          body,
        ],
      ),
    );
  }
}