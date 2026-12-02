import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mindora/models/task.dart';
import 'package:mindora/screens/tasks_page.dart';
import 'package:mindora/services/task_service.dart';
import 'package:mindora/theme/mindora_theme.dart';
import 'package:mindora/widgets/mindora_widgets.dart';

/// In-memory TaskService so the screen can be tested without a server.
class FakeTaskService extends TaskService {
  final tasks = <Task>[
    Task(
      id: 1,
      title: 'Circuit Analysis – Problem Set 4',
      priority: Priority.high,
      dueAt: DateTime.now().add(const Duration(hours: 1)),
      plannedSessions: 2,
      completedSessions: 0,
      isDone: false,
      completedAt: null,
    ),
    const Task(
      id: 2,
      title: 'Submit lab report',
      priority: Priority.low,
      dueAt: null,
      plannedSessions: 1,
      completedSessions: 1,
      isDone: true,
      completedAt: null,
    ),
  ];
  final created = <TaskDraft>[];

  @override
  Future<TaskList> list(TaskFilter filter) async {
    final shown = switch (filter) {
      TaskFilter.done => tasks.where((t) => t.isDone).toList(),
      TaskFilter.all => tasks,
      _ => tasks.where((t) => !t.isDone).toList(),
    };
    return TaskList(
      tasks: shown,
      openCount: tasks.where((t) => !t.isDone).length,
      doneCount: tasks.where((t) => t.isDone).length,
    );
  }

  @override
  Future<Task> create(TaskDraft draft) async {
    created.add(draft);
    final t = Task(
      id: tasks.length + 1,
      title: draft.title,
      priority: draft.priority,
      dueAt: draft.dueAt,
      plannedSessions: draft.plannedSessions,
      completedSessions: 0,
      isDone: false,
      completedAt: null,
    );
    tasks.add(t);
    return t;
  }

  @override
  Future<Task> setDone(int id, bool done) async {
    final i = tasks.indexWhere((t) => t.id == id);
    tasks[i] = tasks[i].copyWith(isDone: done);
    return tasks[i];
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<FakeTaskService> pumpPage(WidgetTester tester) async {
    final service = FakeTaskService();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: MindoraTheme.light(), home: TasksPage(service: service)));
    await tester.pumpAndSettle();
    return service;
  }

  testWidgets('lists tasks with counts and details', (tester) async {
    await pumpPage(tester);
    expect(find.text('1 open · 1 done'), findsOneWidget);
    expect(find.text('Circuit Analysis – Problem Set 4'), findsOneWidget);
    expect(find.textContaining('High · Today'), findsOneWidget);
    expect(find.textContaining('0/2 sessions'), findsOneWidget);
  });

  testWidgets('adds a task from the form', (tester) async {
    final service = await pumpPage(tester);
    await tester.enterText(find.byType(TextField), 'Read Ch. 7 – Signals');
    await tester.tap(find.text('High').last);
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();

    expect(service.created.single.title, 'Read Ch. 7 – Signals');
    expect(service.created.single.priority, Priority.high);
    expect(find.text('2 open · 1 done'), findsOneWidget);
  });

  testWidgets('blank title is not sent', (tester) async {
    final service = await pumpPage(tester);
    await tester.tap(find.text('Add task'));
    await tester.pump();
    expect(service.created, isEmpty);
    expect(find.text('Please enter what needs doing.'), findsOneWidget);
  });

  testWidgets('done filter shows only finished tasks', (tester) async {
    await pumpPage(tester);
    final doneChip = find.widgetWithText(MChip, 'Done');
    await tester.ensureVisible(doneChip);
    await tester.tap(doneChip);
    await tester.pumpAndSettle();
    expect(find.text('Submit lab report'), findsOneWidget);
    expect(find.text('Circuit Analysis – Problem Set 4'), findsNothing);
  });
}
