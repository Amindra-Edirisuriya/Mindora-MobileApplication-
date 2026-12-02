import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mindora/app_state.dart';
import 'package:mindora/screens/focus_page.dart';
import 'package:mindora/services/session_service.dart';
import 'package:mindora/theme/mindora_theme.dart';

class FakeSessionService extends SessionService {
  final saved = <({FocusMode mode, Duration duration, int? taskId})>[];

  @override
  Future<FocusSession> save({
    required FocusMode mode,
    required Duration duration,
    required DateTime startedAt,
    int? taskId,
  }) async {
    saved.add((mode: mode, duration: duration, taskId: taskId));
    return FocusSession(
      id: saved.length,
      taskTitle: null,
      mode: mode,
      durationSeconds: duration.inSeconds,
      startedAt: startedAt,
    );
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('start, finish and save a session linked to the chosen task', (tester) async {
    var now = DateTime(2026, 12, 2, 9);
    final sessions = FakeSessionService();
    AppState.focusTask.value = const FocusTask(id: 7, title: 'Circuit Analysis – Problem Set 4');
    addTearDown(() => AppState.focusTask.value = null);

    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: MindoraTheme.light(),
      home: Scaffold(body: FocusPage(sessions: sessions, clock: () => now)),
    ));

    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Circuit Analysis – Problem Set 4'), findsOneWidget);

    await tester.tap(find.text('Start'));
    now = now.add(const Duration(minutes: 3));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('22:00'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);

    await tester.tap(find.text('Finish & save'));
    await tester.pump();

    expect(sessions.saved.single.duration, const Duration(minutes: 3));
    expect(sessions.saved.single.taskId, 7);
    expect(find.text('Session saved to Productivity'), findsOneWidget);
    expect(find.text('Break'), findsOneWidget);
  });
}
