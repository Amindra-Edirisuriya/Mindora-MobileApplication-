import 'package:flutter/foundation.dart';

/// Where the two backends live.
///
/// Defaults work on the Android emulator (10.0.2.2 = your computer) and on
/// desktop / web / iOS simulator (localhost). For a real phone, pass your
/// computer's IP when running:
///
///   flutter run --dart-define=NODE_API_URL=http://192.168.1.20:5000 \
///               --dart-define=KOTLIN_API_URL=http://192.168.1.20:8080
class ApiConfig {
  static const _nodeOverride = String.fromEnvironment('NODE_API_URL');
  static const _kotlinOverride = String.fromEnvironment('KOTLIN_API_URL');

  static String get _host =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? '10.0.2.2' : 'localhost';

  /// Node.js backend: register, login.
  static String get nodeBaseUrl =>
      _nodeOverride.isNotEmpty ? _nodeOverride : 'http://$_host:5000';

  /// Kotlin (Ktor) server: tasks, focus sessions, stats, dashboard, profile.
  static String get kotlinBaseUrl =>
      _kotlinOverride.isNotEmpty ? _kotlinOverride : 'http://$_host:8080';
}
