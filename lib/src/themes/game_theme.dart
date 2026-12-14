import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Builds text shadows for a theme: a soft glow (neon, terminal) or a hard
/// pixel drop shadow (forest).
typedef ShadowBuilder = List<Shadow> Function(Color color, double strength);

List<Shadow> glowShadows(Color c, double s) => [
      Shadow(color: c.withValues(alpha: (0.9 * s).clamp(0.0, 1.0)), blurRadius: 8),
      Shadow(color: c.withValues(alpha: (0.6 * s).clamp(0.0, 1.0)), blurRadius: 24),
    ];

List<Shadow> blockShadows(Color c, double s) => [
      Shadow(
        color: const Color(0xFF1E140A).withValues(alpha: (0.9 * s).clamp(0.0, 1.0)),
        offset: const Offset(3, 3),
      ),
    ];

/// Everything that makes a theme look and sound different.
/// The three themes are defined in themes.dart.
class GameTheme {
  const GameTheme({
    required this.id,
    required this.name,
    required this.preview,
    required this.bg,
    required this.panel,
    required this.primary,
    required this.secondary,
    required this.text,
    required this.textDim,
    required this.good,
    required this.warn,
    this.miss = const Color(0xFFFF4D6A),
    required this.subtitleColor,
    required this.displayFamily,
    required this.monoFamily,
    required this.bodyFamily,
    this.displayWeight = FontWeight.w800,
    this.displayScale = 1,
    this.monoScale = 1,
    required this.glitch,
    required this.shadowFor,
    required this.buttonShape,
    required this.buttonGlow,
    this.invertSelected = false,
    this.selectedBorder,
    this.buttonBorder = 1.5,
    this.buttonSpacing = 3,
    this.selectPrefix = '▶ ',
    required this.background,
    required this.overlay,
    required this.musicTrack,
    required this.musicName,
    required this.bootHeader,
    required this.bootLines,
    required this.startPrompt,
  });

  final String id;
  final String name;

  /// Colors for the little preview tile in Settings (top to bottom).
  final List<Color> preview;

  // Colors
  final Color bg, panel, primary, secondary, text, textDim, good, warn;

  /// Missed answers and "focus here" areas.
  final Color miss;
  final Color subtitleColor;

  // Fonts (Google Fonts family names)
  final String displayFamily, monoFamily, bodyFamily;
  final FontWeight displayWeight;
  final double displayScale, monoScale;

  // Title + button style
  final bool glitch;
  final ShadowBuilder shadowFor;
  final ShapeBorder Function(BorderSide side) buttonShape;
  final bool buttonGlow;
  final bool invertSelected;
  final Color? selectedBorder;
  final double buttonBorder;
  final double buttonSpacing;
  final String selectPrefix;

  // Scene
  final Widget Function() background;
  final Widget Function() overlay;

  // Audio + text
  final String musicTrack;
  final String musicName;
  final String bootHeader;
  final List<String> bootLines;
  final String startPrompt;

  TextStyle display({
    double size = 48,
    Color? color,
    double spacing = 4,
    List<Shadow>? shadows,
  }) =>
      GoogleFonts.getFont(
        displayFamily,
        fontSize: size * displayScale,
        color: color ?? text,
        letterSpacing: spacing,
        fontWeight: displayWeight,
        shadows: shadows,
      );

  TextStyle mono({double size = 14, Color? color}) => GoogleFonts.getFont(
        monoFamily,
        fontSize: size * monoScale,
        color: color ?? primary,
      );

  /// Readable paragraph text (questions, explanations).
  TextStyle body({double size = 18, Color? color, FontWeight? weight, double? height}) =>
      GoogleFonts.getFont(
        bodyFamily,
        fontSize: size,
        color: color ?? text,
        fontWeight: weight ?? FontWeight.w500,
        height: height ?? 1.4,
      );

  List<Shadow> glow(Color c, {double strength = 1}) => shadowFor(c, strength);

  /// Fonts to download during the loading screen.
  List<TextStyle> get fonts => [
        display(),
        mono(),
        GoogleFonts.getFont(bodyFamily),
      ];

  ThemeData materialTheme() {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: base.colorScheme.copyWith(
        primary: primary,
        secondary: secondary,
        surface: bg,
      ),
      textTheme: GoogleFonts.getTextTheme(bodyFamily, base.textTheme)
          .apply(bodyColor: text, displayColor: text),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: primary.withValues(alpha: 0.2),
        thumbColor: primary,
        overlayColor: primary.withValues(alpha: 0.13),
      ),
    );
  }
}

/// Makes the current theme available to every widget, and rebuilds them
/// when it changes.
class GameThemeScope extends InheritedNotifier<ValueNotifier<GameTheme>> {
  const GameThemeScope({super.key, required super.notifier, required super.child});

  static GameTheme of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<GameThemeScope>()!
      .notifier!
      .value;
}

extension GameThemeContext on BuildContext {
  /// The current game theme: `context.gt.primary`, `context.gt.display()`…
  GameTheme get gt => GameThemeScope.of(this);
}
