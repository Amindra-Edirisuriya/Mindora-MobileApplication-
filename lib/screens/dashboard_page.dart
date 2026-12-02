import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/task.dart';
import '../services/api_client.dart';
import '../services/dashboard_service.dart';
import '../services/task_service.dart';
import '../theme/mindora_theme.dart';
import '../utils/format.dart';
import '../widgets/mindora_widgets.dart';
import '../widgets/task_tile.dart';

/// S02 Dashboard (Home tab): greeting, up next, today's numbers and tasks.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, this.service, this.tasks, this.now});

  final DashboardService? service;
  final TaskService? tasks;
  final DateTime Function()? now;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late final DashboardService _service = widget.service ?? DashboardService();
  late final TaskService _tasks = widget.tasks ?? TaskService();
  DashboardData? _data;
  String? _error;

  DateTime get _now => (widget.now ?? DateTime.now)();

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
      final data = await _service.load();
      if (mounted) setState(() => _data = data);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _toggle(Task task) async {
    try {
      await _tasks.setDone(task.id, !task.isDone);
      AppState.dataChanged();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  String _greeting() {
    final h = _now.hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _subtitle(DashboardData d) {
    final due = d.tasksDueToday;
    final tasks = switch (due) {
      0 => 'nothing due today',
      1 => '1 task due today',
      _ => '$due tasks due today',
    };
    return '${formatDayMonth(_now)} · $tasks';
  }

  String _meta(Task t) {
    if (t.isDone) return 'Done';
    if (t.dueAt == null) return t.priority.label;
    final due = dateOnly(t.dueAt!);
    if (due.isBefore(dateOnly(_now))) return 'Overdue · ${formatShortDate(t.dueAt!)}';
    return hasTime(t.dueAt!) ? 'Due ${formatTime(t.dueAt!)}' : 'Due today';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final d = _data;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        children: [
          Center(child: Text('Mindora', style: serif(size: 20, color: p.deep))),
          const SizedBox(height: 10),
          if (d == null && _error != null)
            ErrorView(message: _error!, onRetry: _load)
          else if (d == null)
            const LoadingView()
          else ...[
            ScreenHeader(
              title: '${_greeting()}, ${d.firstName}',
              subtitle: _subtitle(d),
              trailing: IconTile(
                size: 42,
                onTap: () => AppState.tab.value = AppTab.more,
                child: Text(
                  d.firstName.isEmpty ? '?' : d.firstName[0].toUpperCase(),
                  style: serif(size: 18, color: p.deep),
                  semanticsLabel: 'Profile',
                ),
              ),
            ),
            _UpNextCard(task: d.upNext),
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    value: '${d.focusedTodaySeconds ~/ 60}',
                    unit: 'min',
                    label: 'Focused today',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    value: '${d.tasksDoneToday}/${d.tasksDoneToday + d.tasksDueToday}',
                    label: 'Tasks done',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            MCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text("Today's tasks", style: serif(size: 18, color: p.ink))),
                      TextButton(
                        onPressed: () => AppState.tab.value = AppTab.tasks,
                        child: Text('See all', style: TextStyle(fontSize: 12, color: p.muted)),
                      ),
                    ],
                  ),
                  if (d.todayTasks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text('Nothing due today. Enjoy the calm.', style: TextStyle(color: p.muted)),
                    )
                  else
                    for (var i = 0; i < d.todayTasks.length; i++)
                      TaskTile(
                        task: d.todayTasks[i],
                        subtitle: _meta(d.todayTasks[i]),
                        onToggle: () => _toggle(d.todayTasks[i]),
                        showDivider: i < d.todayTasks.length - 1,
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

/// Deep-green card with the next task and a button to start focusing on it.
class _UpNextCard extends StatelessWidget {
  const _UpNextCard({required this.task});
  final Task? task;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ValueListenableBuilder<int>(
      valueListenable: AppState.focusMinutes,
      builder: (context, minutes, _) => MCard(
        color: p.deep,
        bordered: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(task == null ? 'All clear' : 'Up next', style: TextStyle(fontSize: 12, color: p.sage)),
            const SizedBox(height: 4),
            Text(
              task?.title ?? 'No open tasks. Plan something to focus on.',
              style: serif(size: 20, color: p.onDeep),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: p.bg, foregroundColor: p.deep),
                onPressed: () => task == null
                    ? AppState.tab.value = AppTab.tasks
                    : AppState.startFocus(FocusTask(id: task!.id, title: task!.title)),
                icon: Icon(task == null ? Icons.add_rounded : Icons.play_arrow_rounded),
                label: Text(task == null ? 'Add a task' : 'Start $minutes min focus'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
