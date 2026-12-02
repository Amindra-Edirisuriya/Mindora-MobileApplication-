import 'api_client.dart';

enum FocusMode { pomodoro, stopwatch }

/// A saved focus session (`/api/sessions`).
class FocusSession {
  const FocusSession({
    required this.id,
    required this.taskTitle,
    required this.mode,
    required this.durationSeconds,
    required this.startedAt,
  });

  final int id;
  final String? taskTitle;
  final FocusMode mode;
  final int durationSeconds;
  final DateTime startedAt; // local time

  factory FocusSession.fromJson(Map<String, dynamic> json) => FocusSession(
        id: json['id'] as int,
        taskTitle: json['taskTitle'] as String?,
        mode: json['mode'] == 'stopwatch' ? FocusMode.stopwatch : FocusMode.pomodoro,
        durationSeconds: json['durationSeconds'] as int,
        startedAt: DateTime.parse(json['startedAt'] as String).toLocal(),
      );
}

class SessionService {
  SessionService([ApiClient? api]) : _api = api ?? ApiClient.instance;
  final ApiClient _api;

  Future<FocusSession> save({
    required FocusMode mode,
    required Duration duration,
    required DateTime startedAt,
    int? taskId,
  }) async {
    final data = await _api.post('/api/sessions', {
      'mode': mode.name,
      'durationSeconds': duration.inSeconds,
      'startedAt': startedAt.toUtc().toIso8601String(),
      'taskId': ?taskId,
    });
    return FocusSession.fromJson(data['session'] as Map<String, dynamic>);
  }

  Future<List<FocusSession>> recent({int limit = 20}) async {
    final data = await _api.get('/api/sessions', query: {'limit': '$limit'});
    return (data['sessions'] as List)
        .map((s) => FocusSession.fromJson(s as Map<String, dynamic>))
        .toList();
  }
}
