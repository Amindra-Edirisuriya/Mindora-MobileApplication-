import 'dart:async';

import 'package:flutter/foundation.dart';

import 'session_service.dart';

enum FocusPhase { focus, rest }

/// A focus block that has ended and should be saved.
class CompletedBlock {
  const CompletedBlock({required this.mode, required this.duration, required this.startedAt});
  final FocusMode mode;
  final Duration duration;
  final DateTime startedAt;
}

/// Pomodoro / stopwatch logic, separate from the UI so it can be tested.
///
/// Time is measured from the clock, not by counting ticks, so the timer
/// stays correct if the phone sleeps or the app is in the background.
class FocusTimer extends ChangeNotifier {
  FocusTimer({
    required this._focusLength, // named `focusLength:` by callers
    required this._breakLength, // named `breakLength:` by callers
    this.blocksPerCycle = 4,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final DateTime Function() _now;
  final int blocksPerCycle;
  Duration _focusLength;
  Duration _breakLength;

  FocusMode mode = FocusMode.pomodoro;
  FocusPhase phase = FocusPhase.focus;

  /// 1-based number of the current focus block in the cycle.
  int block = 1;

  /// Called when a pomodoro focus block runs to zero.
  void Function(CompletedBlock block)? onBlockFinished;

  Duration _elapsedBefore = Duration.zero; // time from earlier runs (before pauses)
  DateTime? _runningSince;
  DateTime? _blockStartedAt;
  Timer? _ticker;

  bool get isRunning => _runningSince != null;

  Duration get elapsed =>
      _elapsedBefore + (_runningSince == null ? Duration.zero : _now().difference(_runningSince!));

  Duration get phaseLength => phase == FocusPhase.focus ? _focusLength : _breakLength;

  /// Time left (pomodoro) or time counted (stopwatch).
  Duration get display {
    if (mode == FocusMode.stopwatch) return elapsed;
    final left = phaseLength - elapsed;
    return left.isNegative ? Duration.zero : left;
  }

  /// 0..1 ring progress for pomodoro (full ring when idle).
  double get progressLeft {
    if (mode == FocusMode.stopwatch) return 1;
    final total = phaseLength.inMilliseconds;
    return total == 0 ? 0 : display.inMilliseconds / total;
  }

  bool get hasStarted => elapsed > Duration.zero || isRunning;

  void setLengths({required Duration focus, required Duration rest}) {
    _focusLength = focus;
    _breakLength = rest;
    if (!hasStarted) notifyListeners();
  }

  void setMode(FocusMode m) {
    mode = m;
    _resetAll();
  }

  void start() {
    if (isRunning) return;
    _runningSince = _now();
    _blockStartedAt ??= _runningSince;
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => tick());
    notifyListeners();
  }

  void pause() {
    if (!isRunning) return;
    _elapsedBefore = elapsed;
    _runningSince = null;
    _ticker?.cancel();
    notifyListeners();
  }

  void toggle() => isRunning ? pause() : start();

  /// Back to the start of the current phase.
  void reset() {
    _stop();
    notifyListeners();
  }

  /// Ends the current focus time and returns it for saving (null if nothing to save).
  /// Pomodoro moves on to the break; stopwatch resets to zero.
  CompletedBlock? finish() {
    if (phase == FocusPhase.rest) {
      _nextFocusBlock();
      return null;
    }
    final done = elapsed;
    final started = _blockStartedAt ?? _now().subtract(done);
    if (done.inSeconds < 1) {
      reset();
      return null;
    }
    final result = CompletedBlock(mode: mode, duration: done, startedAt: started);
    if (mode == FocusMode.pomodoro) {
      _startBreak();
    } else {
      reset();
    }
    return result;
  }

  /// Called by the ticker; public so tests can drive it.
  void tick() {
    if (mode == FocusMode.pomodoro && isRunning && elapsed >= phaseLength) {
      if (phase == FocusPhase.focus) {
        final result = CompletedBlock(
          mode: FocusMode.pomodoro,
          duration: _focusLength,
          startedAt: _blockStartedAt ?? _now().subtract(_focusLength),
        );
        _startBreak();
        onBlockFinished?.call(result);
      } else {
        _nextFocusBlock();
      }
      return;
    }
    notifyListeners();
  }

  void _startBreak() {
    _stop();
    phase = FocusPhase.rest;
    notifyListeners();
  }

  void _nextFocusBlock() {
    _stop();
    phase = FocusPhase.focus;
    block = block >= blocksPerCycle ? 1 : block + 1;
    notifyListeners();
  }

  void _resetAll() {
    _stop();
    phase = FocusPhase.focus;
    block = 1;
    notifyListeners();
  }

  void _stop() {
    _ticker?.cancel();
    _ticker = null;
    _runningSince = null;
    _elapsedBefore = Duration.zero;
    _blockStartedAt = null;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

String formatClock(Duration d) {
  final h = d.inHours;
  final m = (d.inMinutes % 60).toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}
