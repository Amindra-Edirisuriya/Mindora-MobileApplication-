import 'package:flutter/material.dart';

import '../app_state.dart';
import 'api_client.dart';

class Settings {
  const Settings({
    required this.focusMinutes,
    required this.breakMinutes,
    required this.reminders,
    required this.darkMode,
  });

  final int focusMinutes;
  final int breakMinutes;
  final bool reminders;
  final bool darkMode;

  factory Settings.fromJson(Map<String, dynamic> json) => Settings(
        focusMinutes: json['focusMinutes'] as int,
        breakMinutes: json['breakMinutes'] as int,
        reminders: json['reminders'] as bool,
        darkMode: json['darkMode'] as bool,
      );

  Settings copyWith({int? focusMinutes, int? breakMinutes, bool? reminders, bool? darkMode}) => Settings(
        focusMinutes: focusMinutes ?? this.focusMinutes,
        breakMinutes: breakMinutes ?? this.breakMinutes,
        reminders: reminders ?? this.reminders,
        darkMode: darkMode ?? this.darkMode,
      );

  Map<String, dynamic> toJson() => {
        'focusMinutes': focusMinutes,
        'breakMinutes': breakMinutes,
        'reminders': reminders,
        'darkMode': darkMode,
      };

  /// Puts these settings into effect across the app (timer lengths, theme).
  void apply() {
    AppState.focusMinutes.value = focusMinutes;
    AppState.breakMinutes.value = breakMinutes;
    AppState.themeMode.value = darkMode ? ThemeMode.dark : ThemeMode.light;
  }
}

class Profile {
  const Profile({required this.fullName, required this.email, required this.settings});

  final String fullName;
  final String email;
  final Settings settings;

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        fullName: json['fullName'] as String,
        email: json['email'] as String,
        settings: Settings.fromJson(json['settings'] as Map<String, dynamic>),
      );
}

class ProfileService {
  ProfileService([ApiClient? api]) : _api = api ?? ApiClient.instance;
  final ApiClient _api;

  Future<Profile> load() async => Profile.fromJson(await _api.get('/api/profile'));

  Future<Settings> saveSettings(Settings s) async {
    final data = await _api.put('/api/settings', s.toJson());
    return Settings.fromJson(data['settings'] as Map<String, dynamic>);
  }

  Future<void> rename(String fullName) => _api.patch('/api/profile', {'fullName': fullName});
}
