import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../themes/game_theme.dart';

/// Title text styled by the theme.
/// Glitch themes: RGB split + random sliced glitch bursts.
/// Calm themes (forest): a gentle float with a hard pixel shadow.
class GlitchText extends StatefulWidget {
  const GlitchText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<GlitchText> createState() => _GlitchTextState();
}

class _Slice {
  const _Slice(this.top, this.height, this.dx);
  final double top, height, dx;
}

class _GlitchTextState extends State<GlitchText>
    with TickerProviderStateMixin {
  final _rand = Random();
  late final Ticker _ticker;
  late final AnimationController _bob = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600))
    ..repeat(reverse: true);
  bool _enabled = true;
  double _nextGlitch = 1.0;
  double _glitchEnd = 0;
  double _lastJitter = 0;
  double _split = 1.5;
  List<_Slice> _slices = const [];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration elapsed) {
    if (!_enabled) return;
    final t = elapsed.inMicroseconds / 1e6;
    if (t >= _nextGlitch) {
      _glitchEnd = t + 0.12 + _rand.nextDouble() * 0.25;
      _nextGlitch = t + 1.5 + _rand.nextDouble() * 3.5;
    }
    final glitching = t < _glitchEnd;
    if (glitching && t - _lastJitter > 0.045) {
      _lastJitter = t;
      setState(() {
        _split = 3 + _rand.nextDouble() * 7;
        _slices = List.generate(
          1 + _rand.nextInt(3),
          (_) => _Slice(_rand.nextDouble() * 0.85,
              0.05 + _rand.nextDouble() * 0.2, (_rand.nextDouble() - 0.5) * 24),
        );
      });
    } else if (!glitching && _slices.isNotEmpty) {
      setState(() {
        _split = 1.5;
        _slices = const [];
      });
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    _enabled = t.glitch;
    final main = Text(
      widget.text,
      style: widget.style.copyWith(shadows: t.glow(t.primary)),
    );

    if (!t.glitch) {
      return AnimatedBuilder(
        animation: _bob,
        builder: (context, child) => Transform.translate(
          offset: Offset(
              0, (-4 + 8 * Curves.easeInOut.transform(_bob.value)).roundToDouble()),
          child: child,
        ),
        child: main,
      );
    }

    Widget tinted(Color c, double dx) => Transform.translate(
          offset: Offset(dx, 0),
          child: Text(widget.text,
              style: widget.style.copyWith(color: c.withValues(alpha: 0.75))),
        );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        tinted(t.primary, -_split),
        tinted(t.secondary, _split),
        main,
        for (final s in _slices)
          ClipRect(
            clipper: _BandClipper(s.top, s.height),
            child: Transform.translate(offset: Offset(s.dx, 0), child: main),
          ),
      ],
    );
  }
}

class _BandClipper extends CustomClipper<Rect> {
  _BandClipper(this.top, this.height);
  final double top, height;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(
      -40, size.height * top, size.width + 80, size.height * height);

  @override
  bool shouldReclip(_BandClipper old) =>
      old.top != top || old.height != height;
}
