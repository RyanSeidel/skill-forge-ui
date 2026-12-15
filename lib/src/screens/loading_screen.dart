import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../brand.dart';
import '../services/audio_service.dart';
import '../themes/game_theme.dart';
import '../themes/themes.dart';
import '../widgets/glitch_text.dart';
import '../widgets/themed_backdrop.dart';
import '../widgets/transitions.dart';

class _BootLine {
  _BootLine(this.text);
  final String text;
  bool done = false;
}

/// Boot-sequence loading screen. Loads audio and fonts while showing a
/// terminal log and progress bar, then waits for "press any key".
/// (The key press also unlocks audio in browsers, which block autoplay.)
///
/// Each game passes in what it needs to load and the screen to open after.
class LoadingScreen extends StatefulWidget {
  const LoadingScreen({
    super.key,
    required this.loadContent,
    required this.loadSaves,
    required this.next,
    this.extraFonts = const [],
    this.contentLines = const {},
  });

  /// Boot step 4: the game's content (questions, rooms...).
  final Future<void> Function() loadContent;

  /// Boot step 5: the player's saved progress.
  final Future<void> Function() loadSaves;

  /// The game's first screen, opened after "press any key".
  final Widget Function() next;

  /// Extra text styles whose fonts should be downloaded during boot.
  final List<TextStyle> extraFonts;

  /// Wording for boot step 4 by theme id, e.g. {'forest': 'Mapping the caves'}.
  /// Themes not listed use their own line.
  final Map<String, String> contentLines;

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  final _rand = Random();
  final _lines = <_BootLine>[];
  double _progress = 0;
  bool _ready = false;
  bool _starting = false;

  late final AnimationController _shake = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 450));
  late final AnimationController _flash = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _shake.dispose();
    _flash.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    final theme = ThemeController.current.value;
    final labels = [...theme.bootLines];
    final content = widget.contentLines[theme.id];
    if (content != null) labels[3] = content;
    final tasks = <Future<void> Function()>[
      () async {},
      AudioService.instance.init,
      () => GoogleFonts.pendingFonts(
          [for (final theme in GameThemes.all) ...theme.fonts, ...widget.extraFonts]),
      widget.loadContent,
      widget.loadSaves,
      () async {},
    ];

    for (var i = 0; i < tasks.length; i++) {
      if (!mounted) return;
      setState(() => _lines.add(_BootLine(labels[i])));
      AudioService.instance.playSfx(Sfx.blip);
      try {
        await Future.wait<void>([
          tasks[i]().timeout(const Duration(seconds: 6)),
          Future<void>.delayed(
              Duration(milliseconds: 280 + _rand.nextInt(320))),
        ]);
      } catch (e) {
        debugPrint('Boot step "${labels[i]}" failed: $e');
      }
      if (!mounted) return;
      setState(() {
        _lines.last.done = true;
        _progress = (i + 1) / tasks.length;
      });
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _start() async {
    if (!_ready || _starting) return;
    _starting = true;
    AudioService.instance.playSfx(Sfx.start);
    unawaited(AudioService.instance.playMusic(context.gt.musicTrack));
    _shake.forward(from: 0);
    _flash.forward(from: 0);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(GlitchRoute<void>(widget.next()));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    return Scaffold(
      body: Focus(
        autofocus: true,
        onKeyEvent: (node, e) {
          if (e is KeyDownEvent) {
            _start();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _start,
          child: AnimatedBuilder(
            animation: Listenable.merge([_shake, _flash]),
            builder: (context, child) {
              final s = _shake.value;
              final amp = _shake.isAnimating ? (1 - s) * 14 : 0.0;
              final flash = _flash.isAnimating
                  ? Curves.easeOut.transform(1 - _flash.value)
                  : 0.0;
              return Stack(
                fit: StackFit.expand,
                children: [
                  Transform.translate(
                    offset: Offset(sin(s * 60) * amp, cos(s * 47) * amp * 0.6),
                    child: child,
                  ),
                  IgnorePointer(
                    child: Opacity(
                      opacity: flash,
                      child: ColoredBox(
                          color: Color.lerp(t.primary, Colors.white, 0.85)!),
                    ),
                  ),
                ],
              );
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                ThemedBackground(dim: _ready ? 0 : 0.6),
                SafeArea(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 600),
                          switchInCurve: Curves.easeOutBack,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: ScaleTransition(
                              scale: Tween(begin: 0.9, end: 1.0).animate(anim),
                              child: child,
                            ),
                          ),
                          child: _ready ? _titleCard(t) : _terminal(t),
                        ),
                      ),
                    ),
                  ),
                ),
                const ThemedOverlay(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _terminal(GameTheme t) {
    return Container(
      key: const ValueKey('terminal'),
      width: 620,
      padding: const EdgeInsets.all(28),
      decoration: ShapeDecoration(
        color: t.panel,
        shape: t.buttonShape(
            BorderSide(color: t.primary.withValues(alpha: 0.6), width: t.buttonBorder)),
        shadows: t.buttonGlow
            ? [BoxShadow(color: t.primary.withValues(alpha: 0.18), blurRadius: 40)]
            : [BoxShadow(color: Colors.black.withValues(alpha: 0.5), offset: const Offset(0, 8))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.bootHeader.replaceAll('{version}', ForgeBrand.version),
              style: t.mono(size: 13, color: t.secondary)),
          const SizedBox(height: 16),
          SizedBox(
            height: 6 * 26.0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final l in _lines) _bootLine(t, l)],
            ),
          ),
          const SizedBox(height: 20),
          _progressBar(t),
        ],
      ),
    );
  }

  Widget _bootLine(GameTheme t, _BootLine line) {
    return SizedBox(
      height: 26,
      child: Row(
        children: [
          Text('> ', style: t.mono(size: 15)),
          Expanded(
            child: TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: line.text.length),
              duration: Duration(milliseconds: line.text.length * 22),
              builder: (context, n, _) => Text(
                line.text.substring(0, n) + (n < line.text.length ? '█' : ''),
                style: t.mono(size: 15, color: t.text),
              ),
            ),
          ),
          line.done
              ? Text('[  OK  ]',
                      style: t.mono(size: 15, color: t.good)
                          .copyWith(shadows: t.glow(t.good, strength: 0.5)))
                  .animate()
                  .fadeIn(duration: 150.ms)
              : Text('[ .... ]', style: t.mono(size: 15, color: t.warn))
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .fade(begin: 0.3, duration: 300.ms),
        ],
      ),
    );
  }

  Widget _progressBar(GameTheme t) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _progress),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('LOADING', style: t.mono(size: 13)),
              const Spacer(),
              Text('${(v * 100).round()}%', style: t.mono(size: 13)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 14,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              border: Border.all(color: t.primary.withValues(alpha: 0.6)),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: v.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [t.primary, t.secondary]),
                    boxShadow: t.buttonGlow
                        ? [BoxShadow(color: t.primary.withValues(alpha: 0.7), blurRadius: 12)]
                        : null,
                  ),
                )
                    .animate(onPlay: (c) => c.repeat())
                    .shimmer(duration: 1200.ms, color: Colors.white54),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _titleCard(GameTheme t) {
    return Column(
      key: const ValueKey('title'),
      mainAxisSize: MainAxisSize.min,
      children: [
        GlitchText(ForgeBrand.title, style: t.display(size: 72, spacing: 10)),
        const SizedBox(height: 10),
        Text(
          ForgeBrand.subtitle,
          style: t.mono(size: 20, color: t.subtitleColor).copyWith(
              letterSpacing: 8, shadows: t.glow(t.subtitleColor)),
        ).animate().fadeIn(delay: 300.ms, duration: 500.ms),
        const SizedBox(height: 70),
        Text(
          t.startPrompt,
          style: t.display(size: 18, spacing: 6, color: t.text)
              .copyWith(shadows: t.glow(t.primary, strength: 0.7)),
        )
            .animate(delay: 700.ms, onPlay: (c) => c.repeat(reverse: true))
            .fade(begin: 0.15, end: 1, duration: 800.ms),
      ],
    );
  }
}
