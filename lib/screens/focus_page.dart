import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/api_client.dart';
import '../services/focus_timer.dart';
import '../services/session_service.dart';
import '../services/task_service.dart';
import '../theme/mindora_theme.dart';
import '../widgets/mindora_widgets.dart';

/// S04 Focus: pomodoro / stopwatch timer linked to a task.
class FocusPage extends StatefulWidget {
  const FocusPage({super.key, this.sessions, this.tasks, this.clock});

  final SessionService? sessions;
  final TaskService? tasks;
  final DateTime Function()? clock;

  @override
  State<FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends State<FocusPage> {
  late final SessionService _sessions = widget.sessions ?? SessionService();
  late final TaskService _tasks = widget.tasks ?? TaskService();
  late final FocusTimer _timer = FocusTimer(
    focusLength: Duration(minutes: AppState.focusMinutes.value),
    breakLength: Duration(minutes: AppState.breakMinutes.value),
    clock: widget.clock,
  );

  @override
  void initState() {
    super.initState();
    _timer.onBlockFinished = (block) => _save(block, auto: true);
    AppState.focusMinutes.addListener(_applyLengths);
    AppState.breakMinutes.addListener(_applyLengths);
  }

  @override
  void dispose() {
    AppState.focusMinutes.removeListener(_applyLengths);
    AppState.breakMinutes.removeListener(_applyLengths);
    _timer.dispose();
    super.dispose();
  }

  void _applyLengths() => _timer.setLengths(
        focus: Duration(minutes: AppState.focusMinutes.value),
        rest: Duration(minutes: AppState.breakMinutes.value),
      );

  Future<void> _save(CompletedBlock block, {bool auto = false}) async {
    try {
      await _sessions.save(
        mode: block.mode,
        duration: block.duration,
        startedAt: block.startedAt,
        taskId: AppState.focusTask.value?.id,
      );
      AppState.dataChanged();
      if (mounted) {
        showMessage(context, auto ? 'Focus block done! Saved to Productivity. Time for a break.' : 'Session saved to Productivity');
      }
    } on ApiException catch (e) {
      if (mounted) showMessage(context, 'Could not save session: ${e.message}');
    }
  }

  void _finish() {
    if (_timer.phase == FocusPhase.rest) {
      _timer.finish(); // skip the break
      return;
    }
    final block = _timer.finish();
    if (block == null) {
      showMessage(context, 'Start the timer first, then finish to save.');
      return;
    }
    _save(block);
  }

  Future<void> _pickTask() async {
    final p = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheet) => FutureBuilder<TaskList>(
        future: _tasks.list(TaskFilter.all),
        builder: (context, snap) {
          Widget body;
          if (snap.hasError) {
            body = Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                snap.error is ApiException ? (snap.error as ApiException).message : 'Could not load tasks.',
                style: TextStyle(color: p.muted),
              ),
            );
          } else if (!snap.hasData) {
            body = const LoadingView();
          } else {
            final open = snap.data!.tasks.where((t) => !t.isDone).toList();
            body = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(Icons.not_interested_rounded, color: p.muted),
                  title: const Text('No linked task'),
                  onTap: () {
                    AppState.focusTask.value = null;
                    Navigator.pop(sheet);
                  },
                ),
                for (final t in open)
                  ListTile(
                    leading: Icon(Icons.radio_button_unchecked, color: p.sage),
                    title: Text(t.title),
                    selected: AppState.focusTask.value?.id == t.id,
                    selectedColor: p.deep,
                    onTap: () {
                      AppState.focusTask.value = FocusTask(id: t.id, title: t.title);
                      Navigator.pop(sheet);
                    },
                  ),
                if (open.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('No open tasks. Add one on the Tasks tab.', style: TextStyle(color: p.muted)),
                  ),
              ],
            );
          }
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text('Link a task', style: serif(size: 20, color: p.deep)),
                  ),
                  const SizedBox(height: 8),
                  body,
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _phaseLabel() {
    if (_timer.mode == FocusMode.stopwatch) return 'Stopwatch';
    if (_timer.phase == FocusPhase.rest) return 'Break';
    return 'Focus block ${_timer.block} of ${_timer.blocksPerCycle}';
  }

  String _mainButtonLabel() {
    if (_timer.isRunning) return 'Pause';
    if (_timer.hasStarted) return 'Resume';
    return _timer.phase == FocusPhase.rest ? 'Start break' : 'Start';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListenableBuilder(
      listenable: Listenable.merge([_timer, AppState.focusTask]),
      builder: (context, _) {
        final linked = AppState.focusTask.value;
        final inBreak = _timer.phase == FocusPhase.rest;
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
          children: [
            const ScreenHeader(title: 'Focus', subtitle: 'One task. One block of time.'),
            _ModeSwitch(
              mode: _timer.mode,
              onChanged: (m) {
                if (_timer.hasStarted && m != _timer.mode) {
                  showMessage(context, 'Timer reset. Finish & save first to keep your time.');
                }
                _timer.setMode(m);
              },
            ),
            const SizedBox(height: 14),
            Center(
              child: SizedBox(
                width: 260,
                height: 260,
                child: CustomPaint(
                  painter: _RingPainter(
                    progress: _timer.progressLeft,
                    track: p.sage.withValues(alpha: 0.5),
                    color: inBreak ? p.gold : p.deep,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatClock(_timer.display),
                          style: serif(size: 50, color: p.ink),
                          semanticsLabel: 'Time ${formatClock(_timer.display)}',
                        ),
                        Text(_phaseLabel(), style: TextStyle(fontSize: 12, color: p.muted)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            MCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              onTap: _pickTask,
              child: Row(
                children: [
                  Icon(Icons.track_changes_rounded, color: p.deep),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Linked task', style: TextStyle(fontSize: 12, color: p.muted)),
                        Text(linked?.title ?? 'No task linked', style: TextStyle(color: p.ink)),
                      ],
                    ),
                  ),
                  Text('Change', style: TextStyle(fontSize: 12, color: p.muted)),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: _timer.toggle,
              icon: Icon(_timer.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded),
              label: Text(_mainButtonLabel()),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _timer.hasStarted ? _timer.reset : null,
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _finish,
                    icon: Icon(inBreak ? Icons.skip_next_rounded : Icons.check_rounded),
                    label: Text(inBreak ? 'Skip break' : 'Finish & save'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Pomodoro | Stopwatch segmented pill.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final FocusMode mode;
  final ValueChanged<FocusMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget option(FocusMode m, String label) {
      final selected = m == mode;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: Material(
            color: selected ? p.deep : Colors.transparent,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => onChanged(m),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: selected ? p.onDeep : p.ink),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: p.chip, borderRadius: BorderRadius.circular(999)),
      child: Row(
        children: [
          option(FocusMode.pomodoro, 'Pomodoro'),
          option(FocusMode.stopwatch, 'Stopwatch'),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.track, required this.color});

  final double progress;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 15.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        base
          ..color = color
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}
