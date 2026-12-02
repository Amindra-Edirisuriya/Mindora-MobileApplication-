import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mindora/screens/stats_page.dart';
import 'package:mindora/services/session_service.dart';
import 'package:mindora/services/stats_service.dart';
import 'package:mindora/theme/mindora_theme.dart';

class FakeStatsService extends StatsService {
  final asked = <int>[];

  @override
  Future<WeeklyStats> weekly({int weeksAgo = 0}) async {
    asked.add(weeksAgo);
    return WeeklyStats(
      weekStart: DateTime(2026, 11, 30),
      dailySeconds: const [2400, 3900, 1800, 5100, 3300, 1200, 0],
      totalSeconds: 17700, // 4h 55m
      changePercent: weeksAgo == 0 ? 18 : -5,
      tasksDone: 14,
      sessions: 19,
      todayIndex: weeksAgo == 0 ? 2 : null,
    );
  }
}

class FakeSessions extends SessionService {
  @override
  Future<List<FocusSession>> recent({int limit = 20}) async => [
        FocusSession(
          id: 1,
          taskTitle: 'Problem Set 4',
          mode: FocusMode.pomodoro,
          durationSeconds: 1500,
          startedAt: DateTime.now(),
        ),
        FocusSession(
          id: 2,
          taskTitle: null,
          mode: FocusMode.stopwatch,
          durationSeconds: 3000,
          startedAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ];
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('shows weekly totals, change, tiles and history', (tester) async {
    final stats = FakeStatsService();
    await tester.pumpWidget(MaterialApp(
      theme: MindoraTheme.light(),
      home: Scaffold(body: StatsPage(stats: stats, sessions: FakeSessions())),
    ));
    await tester.pumpAndSettle();

    expect(find.text('This week'), findsOneWidget);
    expect(find.text('4h 55m'), findsOneWidget);
    expect(find.text('+18% vs last week'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('19'), findsOneWidget);
    expect(find.text('Problem Set 4'), findsOneWidget);
    expect(find.text('25 min · Today'), findsOneWidget);
    expect(find.text('Stopwatch session'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous week'));
    await tester.pumpAndSettle();
    expect(stats.asked.last, 1);
    expect(find.text('Last week'), findsOneWidget);
    expect(find.text('-5% vs last week'), findsOneWidget);
  });
}
