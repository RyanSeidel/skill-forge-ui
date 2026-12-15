import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Sfx { hover, click, start, back, blip }

/// Plays looping background music (with fades) and short sound effects.
///
/// Every call is safe to make even if audio fails to load: errors are logged,
/// never thrown, so a missing file never crashes the game.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  /// Music tracks by name (one per theme). Drop your own files in this
  /// package's assets/audio/ and update these.
  static const Map<String, String> musicTracks = {
    'neon': 'audio/menu_theme.wav',
    'terminal': 'audio/terminal_theme.wav',
    'forest': 'audio/forest_theme.wav',
  };

  static const Map<Sfx, String> _sfxFiles = {
    Sfx.hover: 'audio/sfx_hover.wav',
    Sfx.click: 'audio/sfx_click.wav',
    Sfx.start: 'audio/sfx_start.wav',
    Sfx.back: 'audio/sfx_back.wav',
    Sfx.blip: 'audio/sfx_blip.wav',
  };

  final ValueNotifier<double> musicVolume = ValueNotifier(0.6);
  final ValueNotifier<double> sfxVolume = ValueNotifier(0.8);

  AudioPlayer? _music;
  final List<AudioPlayer> _sfxPlayers = [];
  int _nextSfx = 0;
  String? _currentTrack;
  Timer? _fadeTimer;
  double _liveMusicVolume = 0;
  double _volumeBeforeMute = 0.6;
  bool _initialized = false;

  bool get isMuted => musicVolume.value == 0;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    // The sound files are bundled with this package, so the app sees them
    // at packages/forge_ui/assets/audio/... rather than assets/audio/...
    AudioCache.instance = AudioCache(prefix: 'packages/forge_ui/assets/');
    try {
      final prefs = await SharedPreferences.getInstance();
      musicVolume.value = prefs.getDouble('musicVolume') ?? 0.6;
      sfxVolume.value = prefs.getDouble('sfxVolume') ?? 0.8;
    } catch (e) {
      debugPrint('Audio prefs unavailable: $e');
    }
    try {
      _music = AudioPlayer(playerId: 'music');
      await _music!.setReleaseMode(ReleaseMode.loop);
      for (var i = 0; i < 6; i++) {
        final p = AudioPlayer(playerId: 'sfx$i');
        await p.setReleaseMode(ReleaseMode.stop);
        _sfxPlayers.add(p);
      }
      await AudioCache.instance
          .loadAll([..._sfxFiles.values, ...musicTracks.values]);
    } catch (e) {
      debugPrint('Audio init failed: $e');
    }
  }

  /// Start a music track, fading it in. If another track is playing it fades
  /// out first. Does nothing if this track is already playing.
  Future<void> playMusic(String track,
      {Duration fade = const Duration(milliseconds: 1500)}) async {
    final m = _music;
    final path = musicTracks[track];
    if (m == null || path == null) return;
    if (_currentTrack == track && m.state == PlayerState.playing) return;
    if (_currentTrack != null && m.state == PlayerState.playing) {
      _currentTrack = track;
      await stopMusic(fade: const Duration(milliseconds: 450));
      if (_currentTrack != null && _currentTrack != track) return;
    }
    _currentTrack = track;
    try {
      await m.stop();
      _liveMusicVolume = 0;
      await m.play(AssetSource(path), volume: 0);
      _fadeTo(musicVolume.value, fade);
    } catch (e) {
      debugPrint('Music failed: $e');
    }
  }

  Future<void> stopMusic(
      {Duration fade = const Duration(milliseconds: 600)}) async {
    final done = Completer<void>();
    _fadeTo(0, fade, onDone: () async {
      try {
        await _music?.stop();
      } catch (_) {}
      _currentTrack = null;
      done.complete();
    });
    return done.future;
  }

  void playSfx(Sfx sfx) {
    if (_sfxPlayers.isEmpty || sfxVolume.value <= 0) return;
    final p = _sfxPlayers[_nextSfx];
    _nextSfx = (_nextSfx + 1) % _sfxPlayers.length;
    unawaited(() async {
      try {
        await p.stop();
        await p.play(AssetSource(_sfxFiles[sfx]!), volume: sfxVolume.value);
      } catch (_) {}
    }());
  }

  void setMusicVolume(double v) {
    musicVolume.value = v;
    _fadeTimer?.cancel();
    _liveMusicVolume = v;
    unawaited(_music?.setVolume(v).catchError((_) {}));
    _save('musicVolume', v);
  }

  void setSfxVolume(double v) {
    sfxVolume.value = v;
    _save('sfxVolume', v);
  }

  void toggleMute() {
    if (isMuted) {
      setMusicVolume(_volumeBeforeMute > 0 ? _volumeBeforeMute : 0.6);
    } else {
      _volumeBeforeMute = musicVolume.value;
      setMusicVolume(0);
    }
  }

  void _fadeTo(double target, Duration duration, {VoidCallback? onDone}) {
    _fadeTimer?.cancel();
    final m = _music;
    if (m == null) {
      onDone?.call();
      return;
    }
    const step = Duration(milliseconds: 50);
    final steps = max(1, duration.inMilliseconds ~/ step.inMilliseconds);
    final start = _liveMusicVolume;
    var i = 0;
    _fadeTimer = Timer.periodic(step, (t) {
      i++;
      _liveMusicVolume = (start + (target - start) * (i / steps)).clamp(0, 1);
      unawaited(m.setVolume(_liveMusicVolume).catchError((_) {}));
      if (i >= steps) {
        t.cancel();
        onDone?.call();
      }
    });
  }

  void _save(String key, double v) {
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble(key, v);
      } catch (_) {}
    }());
  }
}
