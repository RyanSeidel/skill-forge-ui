import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// CRT scanlines + vignette (+ optional center tint) drawn over everything.
/// Static, so it costs almost nothing.
class ScanlineOverlay extends StatelessWidget {
  const ScanlineOverlay({
    super.key,
    this.lineAlpha = 0.18,
    this.vignetteAlpha = 0.75,
    this.glow,
  });

  final double lineAlpha;
  final double vignetteAlpha;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ScanlinePainter(lineAlpha, vignetteAlpha, glow),
        ),
      ),
    );
  }
}

class _ScanlinePainter extends CustomPainter {
  const _ScanlinePainter(this.lineAlpha, this.vignetteAlpha, this.glow);
  final double lineAlpha, vignetteAlpha;
  final Color? glow;

  @override
  void paint(Canvas canvas, Size size) {
    if (glow != null) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.radial(size.center(Offset.zero),
              size.longestSide * 0.6, [glow!, glow!.withValues(alpha: 0)]),
      );
    }
    if (lineAlpha > 0) {
      final lines = Paint()..color = Colors.black.withValues(alpha: lineAlpha);
      for (double y = 0; y < size.height; y += 3) {
        canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), lines);
      }
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(
          size.center(Offset.zero),
          size.longestSide * 0.7,
          [Colors.transparent, Colors.black.withValues(alpha: vignetteAlpha)],
          [0.55, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_ScanlinePainter old) =>
      old.lineAlpha != lineAlpha ||
      old.vignetteAlpha != vignetteAlpha ||
      old.glow != glow;
}

/// Subtle random screen flicker, like an old phosphor monitor.
class FlickerOverlay extends StatefulWidget {
  const FlickerOverlay({super.key, required this.color});
  final Color color;

  @override
  State<FlickerOverlay> createState() => _FlickerOverlayState();
}

class _FlickerOverlayState extends State<FlickerOverlay>
    with SingleTickerProviderStateMixin {
  final _rand = Random();
  late final Ticker _ticker;
  double _alpha = 0;
  double _last = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) {
      final t = e.inMicroseconds / 1e6;
      if (t - _last < 0.07) return;
      _last = t;
      setState(() => _alpha = _rand.nextDouble() * 0.035);
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ColoredBox(color: widget.color.withValues(alpha: _alpha)),
      );
}
