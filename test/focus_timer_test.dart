import 'package:flutter_test/flutter_test.dart';
import 'package:mindora/services/focus_timer.dart';
import 'package:mindora/services/session_service.dart';

void main() {
  late DateTime now;
  late FocusTimer timer;

  void advance(Duration d) {
    now = now.add(d);
    timer.tick();
  }

  setUp(() {
    now = DateTime(2026, 12, 2, 9);
    timer = FocusTimer(
      focusLength: const Duration(minutes: 25),
      breakLength: const Duration(minutes: 5),
      clock: () => now,
    );
  });
  tearDown(() => timer.dispose());

  test('counts down from the focus length', () {
    expect(formatClock(timer.display), '25:00');
    timer.start();
    advance(const Duration(minutes: 10, seconds: 30));
    expect(formatClock(timer.display), '14:30');
  });

  test('pause keeps the time; resume continues', () {
    timer.start();
    advance(const Duration(minutes: 5));
    timer.pause();
    now = now.add(const Duration(hours: 1)); // time passes while paused
    expect(formatClock(timer.display), '20:00');
    timer.start();
    advance(const Duration(minutes: 1));
    expect(formatClock(timer.display), '19:00');
  });

  test('a finished focus block is reported, then the break starts', () {
    CompletedBlock? done;
    timer.onBlockFinished = (b) => done = b;
    timer.start();
    final start = now;
    advance(const Duration(minutes: 25));

    expect(done, isNotNull);
    expect(done!.duration, const Duration(minutes: 25));
    expect(done!.startedAt, start);
    expect(timer.phase, FocusPhase.rest);
    expect(formatClock(timer.display), '05:00');
    expect(timer.isRunning, isFalse);
  });

  test('after the break the next block starts and wraps after 4', () {
    timer.block = 4;
    timer.start();
    advance(const Duration(minutes: 25));
    timer.start();
    advance(const Duration(minutes: 5));
    expect(timer.phase, FocusPhase.focus);
    expect(timer.block, 1);
  });

  test('finish early returns the time spent so far', () {
    timer.start();
    advance(const Duration(minutes: 12));
    final block = timer.finish();
    expect(block!.duration, const Duration(minutes: 12));
    expect(timer.phase, FocusPhase.rest);
  });

  test('finish before starting returns nothing', () {
    expect(timer.finish(), isNull);
  });

  test('stopwatch counts up and resets after finishing', () {
    timer.setMode(FocusMode.stopwatch);
    timer.start();
    advance(const Duration(minutes: 42, seconds: 7));
    expect(formatClock(timer.display), '42:07');
    final block = timer.finish();
    expect(block!.mode, FocusMode.stopwatch);
    expect(block.duration, const Duration(minutes: 42, seconds: 7));
    expect(timer.display, Duration.zero);
  });

  test('stopwatch shows hours past 60 minutes', () {
    timer.setMode(FocusMode.stopwatch);
    timer.start();
    advance(const Duration(hours: 1, minutes: 2, seconds: 3));
    expect(formatClock(timer.display), '1:02:03');
  });
}
