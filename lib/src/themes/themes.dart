import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_info.dart';
import '../services/audio_service.dart';
import '../widgets/backgrounds/forest_background.dart';
import '../widgets/backgrounds/neon_background.dart';
import '../widgets/backgrounds/terminal_background.dart';
import '../widgets/overlays.dart';
import 'game_theme.dart';

ShapeBorder _beveled(BorderSide side) =>
    BeveledRectangleBorder(borderRadius: BorderRadius.circular(12), side: side);

ShapeBorder _square(BorderSide side) =>
    RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: side);

class GameThemes {
  /// Synthwave: neon grid, pink horizon, glitching title.
  static final neon = GameTheme(
    id: 'neon',
    name: 'Neon',
    preview: const [Color(0xFF070B1C), Color(0xFF12051C), Color(0xFFFF2BD6)],
    bg: const Color(0xFF05070F),
    panel: const Color(0xE60A0F1E),
    primary: const Color(0xFF00F0FF),
    secondary: const Color(0xFFFF2BD6),
    text: const Color(0xFFE6F1FF),
    textDim: const Color(0xFF7F8BA8),
    good: const Color(0xFF39FF88),
    warn: const Color(0xFFFFD23F),
    subtitleColor: const Color(0xFFFF2BD6),
    displayFamily: 'Orbitron',
    monoFamily: 'Share Tech Mono',
    bodyFamily: 'Rajdhani',
    glitch: true,
    shadowFor: glowShadows,
    buttonShape: _beveled,
    buttonGlow: true,
    background: () => const NeonBackground(),
    overlay: () => const ScanlineOverlay(),
    musicTrack: 'neon',
    musicName: 'Neon Drive',
    bootHeader: 'SYSTEM BOOT // ${AppInfo.version}',
    bootLines: const [
      'INITIALIZING SECURE KERNEL',
      'LOADING AUDIO ENGINE',
      'LOADING TYPEFACES',
      'INDEXING EXAM OBJECTIVES',
      'CALIBRATING FIREWALL',
      'ESTABLISHING SECURE CHANNEL',
    ],
    startPrompt: 'PRESS ANY KEY TO START',
  );

  /// Classic hacker terminal: black screen, green code rain, live log.
  static final terminal = GameTheme(
    id: 'terminal',
    name: 'Terminal',
    preview: const [Color(0xFF000000), Color(0xFF02140A), Color(0xFF33FF66)],
    bg: const Color(0xFF000000),
    panel: const Color(0xEB000A03),
    primary: const Color(0xFF33FF66),
    secondary: const Color(0xFF14963C),
    text: const Color(0xFFC8FFD4),
    textDim: const Color(0xFF4F9A62),
    good: const Color(0xFF33FF66),
    warn: const Color(0xFFE6FF5C),
    miss: const Color(0xFFFF6B4A),
    subtitleColor: const Color(0xFF33FF66),
    displayFamily: 'VT323',
    monoFamily: 'VT323',
    bodyFamily: 'Share Tech Mono',
    displayWeight: FontWeight.w400,
    displayScale: 1.3,
    monoScale: 1.3,
    glitch: true,
    shadowFor: glowShadows,
    buttonShape: _square,
    buttonGlow: true,
    invertSelected: true,
    buttonSpacing: 3,
    selectPrefix: '> ',
    background: () => const TerminalBackground(),
    overlay: () => const Stack(
      fit: StackFit.expand,
      children: [
        ScanlineOverlay(
          lineAlpha: 0.3,
          vignetteAlpha: 0.85,
          glow: Color(0x1233FF66),
        ),
        FlickerOverlay(color: Color(0xFF33FF66)),
      ],
    ),
    musicTrack: 'terminal',
    musicName: 'Root Access',
    bootHeader: 'root@skillforge:~# ./boot.sh',
    bootLines: const [
      'MOUNTING ENCRYPTED VOLUME',
      'LOADING AUDIO DRIVERS',
      'LOADING TERMINAL FONTS',
      'SCANNING EXAM OBJECTIVES',
      'BYPASSING FIREWALL (AUTHORIZED)',
      'ACCESS GRANTED',
    ],
    startPrompt: '> PRESS ANY KEY_',
  );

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

  static final List<GameTheme> all = [neon, terminal, forest];

  static GameTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => neon);
}

/// Holds the current theme, saves the player's choice and switches music.
class ThemeController {
  ThemeController._();

  static final ValueNotifier<GameTheme> current =
      ValueNotifier(GameThemes.neon);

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
