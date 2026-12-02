import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/app_shell.dart';
import 'screens/login_page.dart';
import 'services/auth_service.dart';
import 'theme/mindora_theme.dart';

void main() {
  runApp(const MindoraApp());
}

class MindoraApp extends StatelessWidget {
  const MindoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppState.themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'Mindora',
        debugShowCheckedModeBanner: false,
        navigatorKey: AppState.navigatorKey,
        theme: MindoraTheme.light(),
        darkTheme: MindoraTheme.dark(),
        themeMode: mode,
        home: const AuthGate(),
      ),
    );
  }
}

/// Opens the app if a login token is saved, otherwise the login screen.
/// An expired token is caught by the first API call, which logs out.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: AuthService.isLoggedIn(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return snapshot.data! ? const AppShell() : const LoginPage();
      },
    );
  }
}
