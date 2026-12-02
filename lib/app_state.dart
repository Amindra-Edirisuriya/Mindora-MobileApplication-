import 'package:flutter/material.dart';

import 'screens/login_page.dart';
import 'services/auth_service.dart';

/// Small app-wide state shared between screens.
class AppState {
  AppState._();

  /// Lets non-widget code (e.g. the API client) open the login screen.
  static final navigatorKey = GlobalKey<NavigatorState>();

  /// Light / dark mode. Changed from the Profile / Settings screen.
  static final themeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

  /// Selected bottom-nav tab in [AppShell].
  static final tab = ValueNotifier<int>(AppTab.home);

  /// Task picked for the next focus session (null = no linked task).
  static final focusTask = ValueNotifier<FocusTask?>(null);

  /// Pomodoro lengths in minutes (Profile / Settings can change them).
  static final focusMinutes = ValueNotifier<int>(25);
  static final breakMinutes = ValueNotifier<int>(5);

  /// Bumped whenever tasks or sessions change, so other screens can reload.
  static final dataVersion = ValueNotifier<int>(0);

  static void dataChanged() => dataVersion.value++;

  /// Switches to the Focus tab with [task] linked.
  static void startFocus(FocusTask? task) {
    focusTask.value = task;
    tab.value = AppTab.focus;
  }

  /// Deletes the saved token and goes back to the login screen.
  static Future<void> logout() async {
    // Several tabs can get "token expired" at the same moment; log out once.
    if (_loggingOut) return;
    _loggingOut = true;
    try {
      await AuthService.logout();
      tab.value = AppTab.home;
      focusTask.value = null;
      themeMode.value = ThemeMode.light;
      navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (_) => false,
      );
    } finally {
      _loggingOut = false;
    }
  }

  static bool _loggingOut = false;
}

class AppTab {
  static const home = 0;
  static const tasks = 1;
  static const focus = 2;
  static const stats = 3;
  static const more = 4;
}

/// The task a focus session is linked to.
class FocusTask {
  const FocusTask({required this.id, required this.title});
  final int id;
  final String title;
}
