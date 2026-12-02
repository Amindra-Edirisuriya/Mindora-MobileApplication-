import '../models/task.dart';
import 'api_client.dart';

enum TaskFilter { all, today, upcoming, done }

class TaskList {
  const TaskList({required this.tasks, required this.openCount, required this.doneCount});
  final List<Task> tasks;
  final int openCount;
  final int doneCount;
}

/// Tasks API on the Kotlin server.
class TaskService {
  TaskService([ApiClient? api]) : _api = api ?? ApiClient.instance;
  final ApiClient _api;

  Future<TaskList> list(TaskFilter filter) async {
    final data = await _api.get('/api/tasks', query: {
      'filter': filter.name,
      'utcOffset': utcOffsetMinutes(),
    });
    return TaskList(
      tasks: (data['tasks'] as List).map((t) => Task.fromJson(t as Map<String, dynamic>)).toList(),
      openCount: data['openCount'] as int,
      doneCount: data['doneCount'] as int,
    );
  }

  Future<Task> create(TaskDraft draft) async {
    final data = await _api.post('/api/tasks', {
      'title': draft.title,
      'priority': draft.priority.name,
      'dueAt': draft.dueAt?.toUtc().toIso8601String(),
      'plannedSessions': draft.plannedSessions,
    });
    return Task.fromJson(data['task'] as Map<String, dynamic>);
  }

  Future<Task> update(int id, TaskDraft draft) async {
    final data = await _api.patch('/api/tasks/$id', {
      'title': draft.title,
      'priority': draft.priority.name,
      'plannedSessions': draft.plannedSessions,
      if (draft.dueAt == null) 'clearDueAt': true else 'dueAt': draft.dueAt!.toUtc().toIso8601String(),
    });
    return Task.fromJson(data['task'] as Map<String, dynamic>);
  }

  Future<Task> setDone(int id, bool done) async {
    final data = await _api.patch('/api/tasks/$id', {'isDone': done});
    return Task.fromJson(data['task'] as Map<String, dynamic>);
  }

  Future<void> delete(int id) => _api.delete('/api/tasks/$id');
}
