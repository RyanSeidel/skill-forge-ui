import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'scene.dart';

const _cyan = Color(0xFF00F0FF);
const _magenta = Color(0xFFFF2BD6);

/// Synthwave background: perspective grid floor, falling data rain,
/// glowing particles and a pink horizon, with mouse parallax.
class NeonBackground extends StatelessWidget {
  const NeonBackground({super.key});

  @override
  Widget build(BuildContext context) => SceneTicker(
        painter: (repaint, time, pointer) =>
            _NeonPainter(repaint, time, pointer, _Scene(Random(7))),
      );
}

class _RainColumn {
  _RainColumn(Random r)
      : x = r.nextDouble(),
        speed = 50 + r.nextDouble() * 150,
        length = 6 + r.nextInt(16),
        phase = r.nextDouble() * 2000,
        seed = r.nextInt(1000),
        depth = 0.3 + r.nextDouble() * 0.7;
  final double x, speed, phase, depth;
  final int length, seed;
}

class _Particle {
  _Particle(Random r)
      : x = r.nextDouble(),
        y = r.nextDouble(),
        speed = 0.01 + r.nextDouble() * 0.04,
        size = 0.8 + r.nextDouble() * 2.2,
        twinkle = r.nextDouble() * pi * 2,
        magenta = r.nextDouble() < 0.3;
  final double x, y, speed, size, twinkle;
  final bool magenta;
}

class _Scene {
  _Scene(Random r)
      : rain = List.generate(70, (_) => _RainColumn(r)),
        particles = List.generate(70, (_) => _Particle(r));
  final List<_RainColumn> rain;
  final List<_Particle> particles;

  static const glyphs = '01ABCDEF#\$%&<>/\\{}[]=+*';
  static const cell = 16.0;

  // Cached text painters: [glyph][brightness level].
  static final List<List<TextPainter>> painters = List.generate(
    glyphs.length,
    (g) => List.generate(5, (level) {
      final color = level == 0
          ? const Color(0xFFCFFFFF)
          : _cyan.withValues(alpha: 0.55 - level * 0.1);
      return TextPainter(
        text: TextSpan(
          text: glyphs[g],
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontFamily: 'Consolas',
            fontFamilyFallback: const ['Courier New', 'monospace'],
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    }),
  );
}

class _NeonPainter extends CustomPainter {
  _NeonPainter(Listenable repaint, this.time, this.pointer, this.scene)
      : super(repaint: repaint);

  final double Function() time;
  final Offset Function() pointer;
  final _Scene scene;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time();
    final p = pointer();
    final w = size.width, h = size.height;

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, h), [
          const Color(0xFF070B1C),
          const Color(0xFF05070F),
          const Color(0xFF12051C),
        ], [0, 0.55, 1]),
    );

    _paintRain(canvas, size, t, p);

    final horizon = h * 0.62 + p.dy * 10;
    final vanishX = w / 2 - p.dx * 40;

    canvas.drawRect(
      Rect.fromLTWH(0, horizon - h * 0.25, w, h * 0.5),
      Paint()
        ..shader = ui.Gradient.radial(Offset(vanishX, horizon), w * 0.55, [
          _magenta.withValues(alpha: 0.28),
          _magenta.withValues(alpha: 0.0),
        ]),
    );

    _paintGrid(canvas, size, t, horizon, vanishX);
    _paintParticles(canvas, size, t, p);

    final line = Paint()
      ..color = _magenta.withValues(alpha: 0.9)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(0, horizon), Offset(w, horizon), line);
    canvas.drawLine(
      Offset(0, horizon),
      Offset(w, horizon),
      line
        ..strokeWidth = 6
        ..color = _magenta.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
  }

  void _paintGrid(
      Canvas canvas, Size size, double t, double horizon, double vanishX) {
    final w = size.width, h = size.height;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, horizon, w, h));

    final shader = ui.Gradient.linear(Offset(0, horizon), Offset(0, h), [
      _cyan.withValues(alpha: 0.0),
      _cyan.withValues(alpha: 0.55),
      _magenta.withValues(alpha: 0.7),
    ], [0, 0.45, 1]);
    final thin = Paint()
      ..shader = shader
      ..strokeWidth = 1.2;
    final glow = Paint()
      ..shader = shader
      ..strokeWidth = 4
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    const lines = 18;
    final scroll = (t * 0.35) % 1.0;
    for (var i = 0; i < lines; i++) {
      final z = (i + scroll) / lines;
      final y = horizon + (h - horizon) * pow(z, 2.4);
      for (final paint in [glow, thin]) {
        canvas.drawLine(Offset(0, y), Offset(w, y), paint);
      }
    }
    for (var j = -16; j <= 16; j++) {
      final bottomX = w / 2 + j * w * 0.09;
      for (final paint in [glow, thin]) {
        canvas.drawLine(Offset(vanishX, horizon), Offset(bottomX, h), paint);
      }
    }
    canvas.restore();
  }

  void _paintRain(Canvas canvas, Size size, double t, Offset p) {
    final w = size.width, h = size.height * 0.66;
    const cell = _Scene.cell;
    final glyphCount = _Scene.glyphs.length;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, w, h));
    final flick = (t * 8).floor();
    for (final col in scene.rain) {
      final x = col.x * w - p.dx * 25 * col.depth;
      final span = h + col.length * cell;
      final head = (col.phase + t * col.speed * col.depth) % span;
      for (var k = 0; k < col.length; k++) {
        final y = head - k * cell;
        if (y < -cell || y > h) continue;
        final level = k == 0 ? 0 : min(4, 1 + (k * 4 ~/ col.length));
        final g = (col.seed + k * 7 + (k.isEven ? flick : 0)) % glyphCount;
        _Scene.painters[g][level]
            .paint(canvas, Offset(x, y - p.dy * 10 * col.depth));
      }
    }
    canvas.restore();
  }

  void _paintParticles(Canvas canvas, Size size, double t, Offset p) {
    final paint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    for (final pt in scene.particles) {
      final y = ((pt.y - t * pt.speed) % 1.0) * size.height;
      final x = pt.x * size.width +
          sin(t * 0.6 + pt.twinkle) * 12 -
          p.dx * 50 * pt.size / 3;
      final a = 0.4 + 0.6 * (0.5 + 0.5 * sin(t * 2.5 + pt.twinkle));
      paint.color =
          (pt.magenta ? _magenta : _cyan).withValues(alpha: a);
      canvas.drawCircle(Offset(x, y - p.dy * 20), pt.size * 1.6, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
