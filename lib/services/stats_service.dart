import 'api_client.dart';

class WeeklyStats {
  const WeeklyStats({
    required this.weekStart,
    required this.dailySeconds,
    required this.totalSeconds,
    required this.changePercent,
    required this.tasksDone,
    required this.sessions,
    required this.todayIndex,
  });

  final DateTime weekStart; // Monday
  final List<int> dailySeconds; // Monday first
  final int totalSeconds;
  final int? changePercent;
  final int tasksDone;
  final int sessions;
  final int? todayIndex;

  factory WeeklyStats.fromJson(Map<String, dynamic> json) => WeeklyStats(
        weekStart: DateTime.parse(json['weekStart'] as String),
        dailySeconds: (json['dailySeconds'] as List).cast<int>(),
        totalSeconds: json['totalSeconds'] as int,
        changePercent: json['changePercent'] as int?,
        tasksDone: json['tasksDone'] as int,
        sessions: json['sessions'] as int,
        todayIndex: json['todayIndex'] as int?,
      );
}

class StatsService {
  StatsService([ApiClient? api]) : _api = api ?? ApiClient.instance;
  final ApiClient _api;

  Future<WeeklyStats> weekly({int weeksAgo = 0}) async {
    final data = await _api.get('/api/stats/weekly', query: {
      'utcOffset': utcOffsetMinutes(),
      'weeksAgo': '$weeksAgo',
    });
    return WeeklyStats.fromJson(data);
  }
}
