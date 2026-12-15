import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/audio_service.dart';
import '../widgets/backgrounds/forest_background.dart';
import '../widgets/overlays.dart';
import 'game_theme.dart';

ShapeBorder _square(BorderSide side) =>
    RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: side);

class GameThemes {
  /// Blocky pixel-art forest: sky, clouds, trees, falling leaves.
  static final forest = GameTheme(
    id: 'forest',
    name: 'Forest',
    preview: const [Color(0xFF5DB7F0), Color(0xFF5BBF45), Color(0xFF8B5A2B)],
    bg: const Color(0xFF5DB7F0),
    panel: const Color(0xEB2B1D0E),
    primary: const Color(0xFF8FD14F),
    secondary: const Color(0xFFFFD34E),
    text: const Color(0xFFFFF8E7),
    textDim: const Color(0xFFD9C9A8),
    good: const Color(0xFF8FD14F),
    warn: const Color(0xFFFFD34E),
    miss: const Color(0xFFFF6A4D),
    subtitleColor: const Color(0xFFFFF3B0),
    displayFamily: 'Pixelify Sans',
    monoFamily: 'VT323',
    // Plain rounded font for questions and explanations; pixel font stays
    // on titles and buttons.
    bodyFamily: 'Nunito',
    displayWeight: FontWeight.w700,
    monoScale: 1.3,
    glitch: false,
    shadowFor: blockShadows,
    buttonShape: _square,
    buttonGlow: false,
    selectedBorder: const Color(0xFFFFD34E),
    buttonBorder: 3,
    buttonSpacing: 1.5,
    selectPrefix: '► ',
    background: () => const ForestBackground(),
    overlay: () => const ScanlineOverlay(lineAlpha: 0, vignetteAlpha: 0.35),
    musicTrack: 'forest',
    musicName: 'Forest Path',
    bootHeader: 'Loading world...',
    bootLines: const [
      'Planting trees',
      'Tuning birdsong',
      'Carving the letters',
      'Gathering exam objectives',
      'Building a shelter',
      'Lighting the campfire',
    ],
    startPrompt: 'Press any key to begin',
  );

  /// Every theme the player can pick. Neon and Terminal were removed
  /// (they lagged); add a new GameTheme here and Settings shows a picker again.
  static final List<GameTheme> all = [forest];

  static GameTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => forest);
}

/// Holds the current theme, saves the player's choice and switches music.
class ThemeController {
  ThemeController._();

  static final ValueNotifier<GameTheme> current =
      ValueNotifier(GameThemes.forest);

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      current.value = GameThemes.byId(prefs.getString('theme'));
    } catch (_) {}
  }

  static void select(GameTheme theme) {
    if (theme.id == current.value.id) return;
    current.value = theme;
    unawaited(AudioService.instance.playMusic(theme.musicTrack));
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('theme', theme.id);
      } catch (_) {}
    }());
  }
}
