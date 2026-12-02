import '../models/task.dart';
import 'api_client.dart';

class DashboardData {
  const DashboardData({
    required this.fullName,
    required this.focusedTodaySeconds,
    required this.tasksDueToday,
    required this.tasksDoneToday,
    required this.upNext,
    required this.todayTasks,
  });

  final String fullName;
  final int focusedTodaySeconds;
  final int tasksDueToday;
  final int tasksDoneToday;
  final Task? upNext;
  final List<Task> todayTasks;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  factory DashboardData.fromJson(Map<String, dynamic> json) => DashboardData(
        fullName: json['fullName'] as String,
        focusedTodaySeconds: json['focusedTodaySeconds'] as int,
        tasksDueToday: json['tasksDueToday'] as int,
        tasksDoneToday: json['tasksDoneToday'] as int,
        upNext: json['upNext'] == null ? null : Task.fromJson(json['upNext'] as Map<String, dynamic>),
        todayTasks:
            (json['todayTasks'] as List).map((t) => Task.fromJson(t as Map<String, dynamic>)).toList(),
      );
}

class DashboardService {
  DashboardService([ApiClient? api]) : _api = api ?? ApiClient.instance;
  final ApiClient _api;

  Future<DashboardData> load() async {
    final data = await _api.get('/api/dashboard', query: {'utcOffset': utcOffsetMinutes()});
    return DashboardData.fromJson(data);
  }
}
