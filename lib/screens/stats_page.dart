import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/api_client.dart';
import '../services/session_service.dart';
import '../services/stats_service.dart';
import '../theme/mindora_theme.dart';
import '../utils/format.dart';
import '../widgets/mindora_widgets.dart';
import '../widgets/week_bar_chart.dart';

/// S09 Productivity: weekly focus time, tasks done, sessions and history.
class StatsPage extends StatefulWidget {
  const StatsPage({super.key, this.stats, this.sessions});

  final StatsService? stats;
  final SessionService? sessions;

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  late final StatsService _stats = widget.stats ?? StatsService();
  late final SessionService _sessions = widget.sessions ?? SessionService();

  int _weeksAgo = 0;
  WeeklyStats? _week;
  List<FocusSession>? _history;
  String? _error;

  @override
  void initState() {
    super.initState();
    AppState.dataVersion.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    AppState.dataVersion.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final results = await Future.wait([
        _stats.weekly(weeksAgo: _weeksAgo),
        _sessions.recent(limit: 10),
      ]);
      if (!mounted) return;
      setState(() {
        _week = results[0] as WeeklyStats;
        _history = results[1] as List<FocusSession>;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _changeWeek(int delta) {
    setState(() {
      _weeksAgo += delta;
      _week = null;
    });
    _load();
  }

  String _weekLabel() {
    if (_weeksAgo == 0) return 'This week';
    if (_weeksAgo == 1) return 'Last week';
    final start = _week?.weekStart;
    return start == null ? '$_weeksAgo weeks ago' : 'Week of ${formatShortDate(start)}';
  }

  String _when(DateTime d) {
    final diff = dateOnly(DateTime.now()).difference(dateOnly(d)).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return weekdayShort(d);
    return formatShortDate(d);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final week = _week;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
        children: [
          ScreenHeader(
            title: 'Productivity',
            subtitle: _weekLabel(),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Previous week',
                  onPressed: () => _changeWeek(1),
                  icon: Icon(Icons.chevron_left_rounded, color: p.deep),
                ),
                IconButton(
                  tooltip: 'Next week',
                  onPressed: _weeksAgo == 0 ? null : () => _changeWeek(-1),
                  icon: Icon(Icons.chevron_right_rounded, color: _weeksAgo == 0 ? p.line : p.deep),
                ),
              ],
            ),
          ),
          if (_error != null && week == null)
            ErrorView(message: _error!, onRetry: _load)
          else if (week == null)
            const LoadingView()
          else ...[
            MCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(formatMinutes(week.totalSeconds ~/ 60), style: serif(size: 30, color: p.ink)),
                      ),
                      if (week.changePercent != null) _ChangeTag(percent: week.changePercent!),
                    ],
                  ),
                  Text('Total focus time', style: TextStyle(fontSize: 12, color: p.muted)),
                  const SizedBox(height: 12),
                  WeekBarChart(dailySeconds: week.dailySeconds, highlightIndex: week.todayIndex),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(child: StatTile(value: '${week.tasksDone}', label: 'Tasks done')),
                const SizedBox(width: 10),
                Expanded(child: StatTile(value: '${week.sessions}', label: 'Sessions')),
              ],
            ),
            const SizedBox(height: 12),
            MCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Session history', style: serif(size: 18, color: p.ink)),
                  const SizedBox(height: 6),
                  if (_history == null || _history!.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No sessions yet. Start one on the Focus tab.',
                        style: TextStyle(color: p.muted),
                      ),
                    )
                  else
                    for (var i = 0; i < _history!.length; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: i < _history!.length - 1 ? Border(bottom: BorderSide(color: p.line)) : null,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _history![i].taskTitle ??
                                    (_history![i].mode == FocusMode.stopwatch ? 'Stopwatch session' : 'Focus session'),
                                style: TextStyle(color: p.ink),
                              ),
                            ),
                            Text(
                              '${formatMinutes((_history![i].durationSeconds / 60).round())} · ${_when(_history![i].startedAt)}',
                              style: TextStyle(fontSize: 12, color: p.muted),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "+18% vs last week" pill.
class _ChangeTag extends StatelessWidget {
  const _ChangeTag({required this.percent});
  final int percent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final up = percent >= 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: p.chip, borderRadius: BorderRadius.circular(999)),
      child: Text(
        '${up ? '+' : ''}$percent% vs last week',
        style: TextStyle(fontSize: 11, color: up ? p.deep : p.red),
      ),
    );
  }
}
