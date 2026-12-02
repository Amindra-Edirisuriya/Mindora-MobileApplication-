import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mindora/app_state.dart';
import 'package:mindora/screens/profile_page.dart';
import 'package:mindora/services/profile_service.dart';
import 'package:mindora/theme/mindora_theme.dart';

class FakeProfile extends ProfileService {
  Settings settings = const Settings(focusMinutes: 50, breakMinutes: 10, reminders: true, darkMode: false);
  final saved = <Settings>[];

  @override
  Future<Profile> load() async =>
      Profile(fullName: 'Nimal Perera', email: 'nimal@uni.lk', settings: settings);

  @override
  Future<Settings> saveSettings(Settings s) async {
    saved.add(s);
    return s;
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(() {
    AppState.focusMinutes.value = 25;
    AppState.breakMinutes.value = 5;
    AppState.themeMode.value = ThemeMode.light;
  });

  testWidgets('loads profile and applies saved settings to the app', (tester) async {
    final service = FakeProfile();
    await tester.pumpWidget(MaterialApp(
      theme: MindoraTheme.light(),
      home: Scaffold(body: ProfilePage(service: service)),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Nimal Perera'), findsOneWidget);
    expect(find.text('nimal@uni.lk'), findsOneWidget);
    expect(find.text('50 min'), findsOneWidget);
    expect(AppState.focusMinutes.value, 50);
    expect(AppState.breakMinutes.value, 10);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(AppState.themeMode.value, ThemeMode.dark);
    expect(service.saved.single.darkMode, isTrue);
  });
}
