import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../services/audio_service.dart';
import '../theme.dart';
import '../widgets/cyber_background.dart';
import '../widgets/glitch_text.dart';
import '../widgets/transitions.dart';
import 'main_menu_screen.dart';

class _BootLine {
  _BootLine(this.text);
  final String text;
  bool done = false;
}

/// Boot-sequence loading screen. Loads audio and fonts while showing a
/// terminal log and progress bar, then waits for "press any key".
/// (The key press also unlocks audio in browsers, which block autoplay.)
class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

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
    final steps = <(String, Future<void> Function())>[
      ('INITIALIZING SECURE KERNEL', () async {}),
      ('LOADING AUDIO ENGINE', AudioService.instance.init),
      (
        'LOADING TYPEFACES',
        () => GoogleFonts.pendingFonts([
              GoogleFonts.orbitron(),
              GoogleFonts.shareTechMono(),
              GoogleFonts.rajdhani(),
            ])
      ),
      ('INDEXING EXAM OBJECTIVES', () async {}),
      ('CALIBRATING FIREWALL', () async {}),
      ('ESTABLISHING SECURE CHANNEL', () async {}),
    ];

    for (var i = 0; i < steps.length; i++) {
      if (!mounted) return;
      setState(() => _lines.add(_BootLine(steps[i].$1)));
      AudioService.instance.playSfx(Sfx.blip);
      try {
        await Future.wait<void>([
          steps[i].$2().timeout(const Duration(seconds: 5)),
          Future<void>.delayed(
              Duration(milliseconds: 280 + _rand.nextInt(320))),
        ]);
      } catch (e) {
        debugPrint('Boot step "${steps[i].$1}" failed: $e');
      }
      if (!mounted) return;
      setState(() {
        _lines.last.done = true;
        _progress = (i + 1) / steps.length;
      });
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _start() async {
    if (!_ready || _starting) return;
    _starting = true;
    AudioService.instance.playSfx(Sfx.start);
    unawaited(AudioService.instance.playMusic('menu'));
    _shake.forward(from: 0);
    _flash.forward(from: 0);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(GlitchRoute<void>(const MainMenuScreen()));
  }

  @override
  Widget build(BuildContext context) {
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
              final flash =
                  _flash.isAnimating ? Curves.easeOut.transform(1 - _flash.value) : 0.0;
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
                      child: const ColoredBox(color: Color(0xFFE8FEFF)),
                    ),
                  ),
                ],
              );
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                CyberBackground(intensity: _ready ? 1 : 0.45),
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
                          child: _ready ? _titleCard() : _terminal(),
                        ),
                      ),
                    ),
                  ),
                ),
                const CrtOverlay(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _terminal() {
    return Container(
      key: const ValueKey('terminal'),
      width: 620,
      padding: const EdgeInsets.all(28),
      decoration: ShapeDecoration(
        color: AppColors.panel,
        shape: BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: AppColors.cyan.withValues(alpha: 0.5)),
        ),
        shadows: [
          BoxShadow(
              color: AppColors.cyan.withValues(alpha: 0.18), blurRadius: 40),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SYSTEM BOOT // ${AppInfo.version}',
              style: monoFont(size: 13, color: AppColors.magenta)),
          const SizedBox(height: 16),
          SizedBox(
            height: 6 * 26.0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final l in _lines) _bootLine(l)],
            ),
          ),
          const SizedBox(height: 20),
          _progressBar(),
        ],
      ),
    );
  }

  Widget _bootLine(_BootLine line) {
    return SizedBox(
      height: 26,
      child: Row(
        children: [
          Text('> ', style: monoFont(size: 15)),
          Expanded(
            child: TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: line.text.length),
              duration: Duration(milliseconds: line.text.length * 22),
              builder: (context, n, _) => Text(
                line.text.substring(0, n) + (n < line.text.length ? '█' : ''),
                style: monoFont(size: 15, color: AppColors.text),
              ),
            ),
          ),
          line.done
              ? Text('[  OK  ]',
                      style: monoFont(size: 15, color: AppColors.green)
                          .copyWith(shadows: neonGlow(AppColors.green, strength: 0.6)))
                  .animate()
                  .fadeIn(duration: 150.ms)
              : Text('[ .... ]',
                      style: monoFont(size: 15, color: AppColors.yellow))
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .fade(begin: 0.3, duration: 300.ms),
        ],
      ),
    );
  }

  Widget _progressBar() {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _progress),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('LOADING', style: monoFont(size: 13)),
              const Spacer(),
              Text('${(v * 100).round()}%', style: monoFont(size: 13)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 14,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.cyan.withValues(alpha: 0.6)),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: v.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppColors.cyan, AppColors.magenta]),
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.cyan.withValues(alpha: 0.7),
                          blurRadius: 12),
                    ],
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

  Widget _titleCard() {
    return Column(
      key: const ValueKey('title'),
      mainAxisSize: MainAxisSize.min,
      children: [
        GlitchText(AppInfo.title, style: displayFont(size: 72, spacing: 10)),
        const SizedBox(height: 10),
        Text(
          AppInfo.subtitle,
          style: monoFont(size: 20, color: AppColors.magenta)
              .copyWith(letterSpacing: 8, shadows: neonGlow(AppColors.magenta)),
        ).animate().fadeIn(delay: 300.ms, duration: 500.ms),
        const SizedBox(height: 70),
        Text(
          'PRESS ANY KEY TO START',
          style: displayFont(size: 18, spacing: 6, color: AppColors.text)
              .copyWith(shadows: neonGlow(AppColors.cyan, strength: 0.7)),
        )
            .animate(delay: 700.ms, onPlay: (c) => c.repeat(reverse: true))
            .fade(begin: 0.15, end: 1, duration: 800.ms),
      ],
    );
  }
}
