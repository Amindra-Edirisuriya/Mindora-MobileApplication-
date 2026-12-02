import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colours from the Mindora UI prototype, in light and dark versions.
///
/// Use them in widgets with `context.palette.deep`, `context.palette.card`, ...
@immutable
class MindoraPalette extends ThemeExtension<MindoraPalette> {
  const MindoraPalette({
    required this.bg,
    required this.card,
    required this.chip,
    required this.sage,
    required this.deep,
    required this.ink,
    required this.muted,
    required this.line,
    required this.onDeep,
    required this.gold,
    required this.red,
    required this.low,
  });

  final Color bg; // screen background
  final Color card; // cards, inputs, bottom bar
  final Color chip; // chips, icon tiles, secondary buttons
  final Color sage; // soft accents, inactive bars, unchecked circles
  final Color deep; // primary green: buttons, headings, active state
  final Color ink; // main text
  final Color muted; // secondary text
  final Color line; // borders and dividers
  final Color onDeep; // text on top of [deep]
  final Color gold; // medium priority
  final Color red; // high priority
  final Color low; // low priority / done

  static const light = MindoraPalette(
    bg: Color(0xFFF6F3EA),
    card: Color(0xFFFBFAF5),
    chip: Color(0xFFE9EEE6),
    sage: Color(0xFFB3C9B8),
    deep: Color(0xFF1F5C4D),
    ink: Color(0xFF17332B),
    muted: Color(0xFF6F7F77),
    line: Color(0xFFDCE3D8),
    onDeep: Colors.white,
    gold: Color(0xFFB8912F),
    red: Color(0xFFB5533C),
    low: Color(0xFF7FA58F),
  );

  static const dark = MindoraPalette(
    bg: Color(0xFF14221D),
    card: Color(0xFF1B2D26),
    chip: Color(0xFF243A32),
    sage: Color(0xFF4F7566),
    deep: Color(0xFF7FBFA5),
    ink: Color(0xFFE8EFE9),
    muted: Color(0xFF93A59C),
    line: Color(0xFF2C443A),
    onDeep: Color(0xFF0E1814),
    gold: Color(0xFFB8912F),
    red: Color(0xFFB5533C),
    low: Color(0xFF7FA58F),
  );

  @override
  MindoraPalette copyWith() => this;

  @override
  MindoraPalette lerp(ThemeExtension<MindoraPalette>? other, double t) {
    if (other is! MindoraPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return MindoraPalette(
      bg: mix(bg, other.bg),
      card: mix(card, other.card),
      chip: mix(chip, other.chip),
      sage: mix(sage, other.sage),
      deep: mix(deep, other.deep),
      ink: mix(ink, other.ink),
      muted: mix(muted, other.muted),
      line: mix(line, other.line),
      onDeep: mix(onDeep, other.onDeep),
      gold: mix(gold, other.gold),
      red: mix(red, other.red),
      low: mix(low, other.low),
    );
  }
}

extension MindoraThemeContext on BuildContext {
  MindoraPalette get palette => Theme.of(this).extension<MindoraPalette>()!;
}

/// Serif display font (Fraunces) used for headings and big numbers.
TextStyle serif({double size = 20, Color? color, FontWeight weight = FontWeight.w600}) =>
    GoogleFonts.fraunces(fontSize: size, fontWeight: weight, color: color);

class MindoraTheme {
  static ThemeData light() => _build(MindoraPalette.light, Brightness.light);
  static ThemeData dark() => _build(MindoraPalette.dark, Brightness.dark);

  static ThemeData _build(MindoraPalette p, Brightness brightness) {
    final base = ThemeData(useMaterial3: true, brightness: brightness);
    // Apply the font by family name: google_fonts' own TextTheme helpers use the
    // separate material_ui package, whose TextTheme type ThemeData won't accept.
    final text = base.textTheme.apply(
      fontFamily: GoogleFonts.figtree().fontFamily,
      bodyColor: p.ink,
      displayColor: p.ink,
    );

    final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(999));
    const buttonPadding = EdgeInsets.symmetric(vertical: 14, horizontal: 20);
    final buttonText = GoogleFonts.figtree(fontWeight: FontWeight.w600, fontSize: 15);

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );

    return base.copyWith(
      scaffoldBackgroundColor: p.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.deep,
        brightness: brightness,
        primary: p.deep,
        onPrimary: p.onDeep,
        surface: p.card,
        onSurface: p.ink,
        error: p.red,
      ),
      textTheme: text,
      extensions: [p],
      appBarTheme: AppBarTheme(backgroundColor: p.bg, foregroundColor: p.ink, elevation: 0),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.deep,
          foregroundColor: p.onDeep,
          shape: pill,
          padding: buttonPadding,
          textStyle: buttonText,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.deep,
          foregroundColor: p.onDeep,
          shape: pill,
          padding: buttonPadding,
          textStyle: buttonText,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: p.chip,
          foregroundColor: p.ink,
          side: BorderSide.none,
          shape: pill,
          padding: buttonPadding,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: p.deep),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.card,
        hintStyle: TextStyle(color: p.muted),
        contentPadding: const EdgeInsets.all(14),
        border: border(p.line),
        enabledBorder: border(p.line),
        focusedBorder: border(p.deep, 1.6),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.chip,
        selectedColor: p.deep,
        labelStyle: TextStyle(color: p.ink, fontSize: 13),
        secondaryLabelStyle: TextStyle(color: p.onDeep, fontSize: 13),
        side: BorderSide.none,
        shape: pill,
        showCheckmark: false,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.deep : p.sage,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      dividerTheme: DividerThemeData(color: p.line, space: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.ink,
        contentTextStyle: TextStyle(color: p.bg),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.deep),
    );
  }
}
