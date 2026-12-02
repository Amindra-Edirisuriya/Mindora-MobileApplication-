import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mindora/app_state.dart';
import 'package:mindora/models/task.dart';
import 'package:mindora/screens/dashboard_page.dart';
import 'package:mindora/services/dashboard_service.dart';
import 'package:mindora/theme/mindora_theme.dart';

class FakeDashboard extends DashboardService {
  FakeDashboard(this.data);
  final DashboardData data;

  @override
  Future<DashboardData> load() async => data;
}

final _now = DateTime(2026, 10, 5, 9, 30); // Monday morning

Task _task(int id, String title, {bool done = false, DateTime? due}) => Task(
      id: id,
      title: title,
      priority: Priority.high,
      dueAt: due,
      plannedSessions: 1,
      completedSessions: 0,
      isDone: done,
      completedAt: null,
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() {
    AppState.tab.value = AppTab.home;
    AppState.focusTask.value = null;
  });

  Future<void> pump(WidgetTester tester, DashboardData data) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: MindoraTheme.light(),
      home: Scaffold(body: DashboardPage(service: FakeDashboard(data), now: () => _now)),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('shows greeting, numbers and today\'s tasks', (tester) async {
    final upNext = _task(1, 'Circuit Analysis – Problem Set 4', due: DateTime(2026, 10, 5, 17));
    await pump(
      tester,
      DashboardData(
        fullName: 'Nimal Perera',
        focusedTodaySeconds: 85 * 60,
        tasksDueToday: 3,
        tasksDoneToday: 2,
        upNext: upNext,
        todayTasks: [upNext, _task(2, 'Submit lab report', done: true)],
      ),
    );

    expect(find.text('Good morning, Nimal'), findsOneWidget);
    expect(find.text('Mon, 5 Oct · 3 tasks due today'), findsOneWidget);
    expect(find.text('2/5'), findsOneWidget);
    expect(find.text('Due 5:00 PM'), findsOneWidget);
    expect(find.text('Start 25 min focus'), findsOneWidget);

    await tester.tap(find.text('Start 25 min focus'));
    expect(AppState.tab.value, AppTab.focus);
    expect(AppState.focusTask.value?.id, 1);
  });

  testWidgets('empty day offers to add a task', (tester) async {
    await pump(
      tester,
      const DashboardData(
        fullName: 'Nimal',
        focusedTodaySeconds: 0,
        tasksDueToday: 0,
        tasksDoneToday: 0,
        upNext: null,
        todayTasks: [],
      ),
    );
    expect(find.text('Mon, 5 Oct · nothing due today'), findsOneWidget);
    await tester.tap(find.text('Add a task'));
    expect(AppState.tab.value, AppTab.tasks);
  });
}
