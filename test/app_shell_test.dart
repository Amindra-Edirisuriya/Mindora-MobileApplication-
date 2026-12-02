import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mindora/app_state.dart';
import 'package:mindora/screens/app_shell.dart';
import 'package:mindora/theme/mindora_theme.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    // No saved token; tabs that call the server just show their error state.
    FlutterSecureStorage.setMockInitialValues({});
  });
  setUp(() => AppState.tab.value = AppTab.home);

  Widget app() => MaterialApp(theme: MindoraTheme.light(), home: const AppShell());

  testWidgets('shows the five bottom nav tabs', (tester) async {
    await tester.pumpWidget(app());
    for (final label in ['Home', 'Tasks', 'Focus', 'Stats', 'More']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('tapping a tab switches the page', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Stats'));
    await tester.pump();
    expect(AppState.tab.value, AppTab.stats);
  });

  test('light and dark palettes are registered on the themes', () {
    expect(MindoraTheme.light().extension<MindoraPalette>(), MindoraPalette.light);
    expect(MindoraTheme.dark().extension<MindoraPalette>(), MindoraPalette.dark);
  });
}
