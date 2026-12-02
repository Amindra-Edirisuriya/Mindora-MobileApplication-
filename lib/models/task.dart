enum Priority {
  high('High'),
  medium('Medium'),
  low('Low');

  const Priority(this.label);
  final String label;

  static Priority parse(String value) =>
      Priority.values.firstWhere((p) => p.name == value, orElse: () => Priority.medium);
}

/// A task as returned by the Kotlin server (`/api/tasks`).
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.priority,
    required this.dueAt,
    required this.plannedSessions,
    required this.completedSessions,
    required this.isDone,
    required this.completedAt,
  });

  final int id;
  final String title;
  final Priority priority;
  final DateTime? dueAt; // local time
  final int plannedSessions;
  final int completedSessions;
  final bool isDone;
  final DateTime? completedAt;

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'] as int,
        title: json['title'] as String,
        priority: Priority.parse(json['priority'] as String),
        dueAt: _date(json['dueAt']),
        plannedSessions: json['plannedSessions'] as int? ?? 1,
        completedSessions: json['completedSessions'] as int? ?? 0,
        isDone: json['isDone'] as bool? ?? false,
        completedAt: _date(json['completedAt']),
      );

  Task copyWith({bool? isDone}) => Task(
        id: id,
        title: title,
        priority: priority,
        dueAt: dueAt,
        plannedSessions: plannedSessions,
        completedSessions: completedSessions,
        isDone: isDone ?? this.isDone,
        completedAt: completedAt,
      );

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String).toLocal();
}

/// Values from the task form, used for both "add" and "edit".
class TaskDraft {
  const TaskDraft({
    required this.title,
    required this.priority,
    required this.dueAt,
    required this.plannedSessions,
  });

  final String title;
  final Priority priority;
  final DateTime? dueAt;
  final int plannedSessions;
}
