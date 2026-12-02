import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/task.dart';
import '../services/api_client.dart';
import '../services/task_service.dart';
import '../theme/mindora_theme.dart';
import '../utils/format.dart';
import '../widgets/mindora_widgets.dart';
import '../widgets/task_form.dart';
import '../widgets/task_tile.dart';

/// S03 Tasks: filter, check off, add, edit and delete tasks.
class TasksPage extends StatefulWidget {
  const TasksPage({super.key, this.service});

  final TaskService? service;

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  late final TaskService _service = widget.service ?? TaskService();
  final _scroll = ScrollController();
  final _newTaskFocus = FocusNode();
  final _formKey = GlobalKey();

  TaskFilter _filter = TaskFilter.all;
  TaskList? _data;
  String? _error;
  bool _loading = true;

  static const _filterLabels = {
    TaskFilter.all: 'All',
    TaskFilter.today: 'Today',
    TaskFilter.upcoming: 'Upcoming',
    TaskFilter.done: 'Done',
  };

  @override
  void initState() {
    super.initState();
    AppState.dataVersion.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    AppState.dataVersion.removeListener(_load);
    _scroll.dispose();
    _newTaskFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _data == null;
      _error = null;
    });
    try {
      final data = await _service.list(_filter);
      if (mounted) setState(() => _data = data);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _setFilter(TaskFilter f) {
    setState(() {
      _filter = f;
      _data = null;
    });
    _load();
  }

  /// Runs [action]; on success refreshes every screen, on failure shows the message.
  Future<bool> _run(Future<void> Function() action, {String? success}) async {
    try {
      await action();
      AppState.dataChanged();
      if (success != null && mounted) showMessage(context, success);
      return true;
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
      return false;
    }
  }

  Future<void> _toggle(Task task) async {
    // Tick the circle straight away, then confirm with the server.
    setState(() {
      _data = TaskList(
        tasks: [for (final t in _data!.tasks) t.id == task.id ? t.copyWith(isDone: !t.isDone) : t],
        openCount: _data!.openCount,
        doneCount: _data!.doneCount,
      );
    });
    final ok = await _run(() => _service.setDone(task.id, !task.isDone));
    if (!ok) _load();
  }

  void _openEditor(Task task) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(sheet).viewInsets.bottom + 18),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Edit task', style: serif(size: 22, color: context.palette.deep)),
              const SizedBox(height: 12),
              TaskForm(
                initial: task,
                submitLabel: 'Save changes',
                onSubmit: (draft) async {
                  final ok = await _run(() => _service.update(task.id, draft), success: 'Task saved');
                  if (ok && sheet.mounted) Navigator.pop(sheet);
                  return ok;
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: task.isDone
                          ? null
                          : () {
                              Navigator.pop(sheet);
                              AppState.startFocus(FocusTask(id: task.id, title: task.title));
                            },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Focus'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: context.palette.red),
                      onPressed: () async {
                        final ok = await _confirmDelete(sheet, task);
                        if (ok && sheet.mounted) Navigator.pop(sheet);
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmDelete(BuildContext ctx, Task task) async {
    final yes = await showDialog<bool>(
      context: ctx,
      builder: (d) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('"${task.title}" will be removed. Focus time already logged is kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true) return false;
    return _run(() => _service.delete(task.id), success: 'Task deleted');
  }

  void _scrollToForm() {
    final ctx = _formKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300));
    }
    _newTaskFocus.requestFocus();
  }

  String _meta(Task t) {
    if (t.isDone) return 'Done';
    final parts = <String>[t.priority.label];
    if (t.dueAt != null) parts.add(formatDue(t.dueAt!));
    if (t.plannedSessions > 1 || t.completedSessions > 0) {
      parts.add('${t.completedSessions}/${t.plannedSessions} sessions');
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final data = _data;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: 'New task',
        backgroundColor: p.deep,
        foregroundColor: p.onDeep,
        shape: const CircleBorder(),
        onPressed: _scrollToForm,
        child: const Icon(Icons.add, size: 28),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 90),
          children: [
            ScreenHeader(
              title: 'Tasks',
              subtitle: data == null ? ' ' : '${data.openCount} open · ${data.doneCount} done',
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in TaskFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: MChip(
                        label: _filterLabels[f]!,
                        selected: _filter == f,
                        onTap: () => _setFilter(f),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const LoadingView()
            else if (_error != null && data == null)
              ErrorView(message: _error!, onRetry: _load)
            else
              MCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: data!.tasks.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          _filter == TaskFilter.done ? 'Nothing finished yet.' : 'No tasks here. Add one below.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.muted),
                        ),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < data.tasks.length; i++)
                            TaskTile(
                              task: data.tasks[i],
                              subtitle: _meta(data.tasks[i]),
                              onToggle: () => _toggle(data.tasks[i]),
                              onTap: () => _openEditor(data.tasks[i]),
                              showDivider: i < data.tasks.length - 1,
                            ),
                        ],
                      ),
              ),
            MCard(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('New task', style: serif(size: 18, color: p.ink)),
                  const SizedBox(height: 10),
                  TaskForm(
                    submitLabel: 'Add task',
                    focusNode: _newTaskFocus,
                    onSubmit: (draft) => _run(() => _service.create(draft), success: 'Task added'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
