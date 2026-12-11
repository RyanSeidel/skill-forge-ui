import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'scene.dart';

/// Blocky pixel-art forest: banded sky, pixel sun, drifting block clouds,
/// two hill layers, oak and pine trees, grass and dirt, falling leaves and
/// floating pollen. Static layers are recorded once into pictures and
/// shifted for parallax, so each frame is cheap.
class ForestBackground extends StatelessWidget {
  const ForestBackground({super.key});

  @override
  Widget build(BuildContext context) => SceneTicker(
        painter: (repaint, time, pointer) =>
            _ForestPainter(repaint, time, pointer),
      );
}

class _Cloud {
  _Cloud(Random r)
      : x0 = r.nextDouble(),
        y = 0.05 + r.nextDouble() * 0.28,
        speed = 6 + r.nextDouble() * 12,
        rows = _shape(r);
  final double x0, y, speed;

  /// Each row: (start block, length in blocks). Row 0 is the top.
  final List<(int, int)> rows;

  int get width => rows.map((r) => r.$1 + r.$2).reduce(max);

  static List<(int, int)> _shape(Random r) {
    final w = 9 + r.nextInt(9);
    final topStart = 2 + r.nextInt(3);
    return [
      (topStart, max(2, w ~/ 2 - r.nextInt(2))),
      (1, w - 2),
      (0, w),
    ];
  }
}

class _Leaf {
  _Leaf(Random r)
      : x = r.nextDouble(),
        y = r.nextDouble(),
        speed = 16 + r.nextDouble() * 28,
        sway = 10 + r.nextDouble() * 26,
        freq = 0.6 + r.nextDouble() * 1.2,
        phase = r.nextDouble() * pi * 2,
        color = const [
          Color(0xFF6CC24A),
          Color(0xFFA8D85A),
          Color(0xFFE9C46A),
          Color(0xFFF4A259),
        ][r.nextInt(4)];
  final double x, y, speed, sway, freq, phase;
  final Color color;
}

class _Mote {
  _Mote(Random r)
      : x = r.nextDouble(),
        y = r.nextDouble(),
        phase = r.nextDouble() * pi * 2;
  final double x, y, phase;
}

class _ForestPainter extends CustomPainter {
  _ForestPainter(Listenable repaint, this.time, this.pointer)
      : super(repaint: repaint);

  final double Function() time;
  final Offset Function() pointer;

  static const _margin = 90.0;
  final _rand = Random(21);
  late final List<_Cloud> _clouds = List.generate(6, (_) => _Cloud(_rand));
  late final List<_Leaf> _leaves = List.generate(28, (_) => _Leaf(_rand));
  late final List<_Mote> _motes = List.generate(22, (_) => _Mote(_rand));

  Size? _built;
  double _b = 8; // block size in pixels
  double _groundY = 0;
  ui.Picture? _sky, _hillsFar, _hillsNear, _trees, _ground;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (_built != size) _build(size);
    final t = time();
    final p = pointer();
    final w = size.width, h = size.height, b = _b;

    canvas.drawPicture(_sky!);

    // Clouds drift right and wrap around.
    final cloudPaint = Paint();
    for (final c in _clouds) {
      final cw = c.width * b;
      final span = w + cw * 2;
      final x = ((c.x0 * span + t * c.speed) % span - cw - p.dx * 6)
          .roundToDouble();
      final y = (c.y * h).roundToDouble();
      for (var ri = 0; ri < c.rows.length; ri++) {
        final (start, len) = c.rows[ri];
        cloudPaint.color = ri == c.rows.length - 1
            ? const Color(0xFFE3F2FB)
            : Colors.white;
        canvas.drawRect(
            Rect.fromLTWH(x + start * b, y + ri * b, len * b, b), cloudPaint);
      }
    }

    void layer(ui.Picture pic, double depth) {
      canvas.save();
      canvas.translate(
          (-_margin - p.dx * 40 * depth).roundToDouble(),
          (-p.dy * 10 * depth).roundToDouble());
      canvas.drawPicture(pic);
      canvas.restore();
    }

    layer(_hillsFar!, 0.15);
    layer(_hillsNear!, 0.3);
    layer(_trees!, 0.65);
    layer(_ground!, 0.65);

    // Falling leaves.
    final leafPaint = Paint();
    for (final l in _leaves) {
      final y = (l.y * (h + 40) + t * l.speed) % (h + 40) - 20;
      final x = l.x * w + sin(t * l.freq + l.phase) * l.sway - p.dx * 30;
      leafPaint.color = l.color;
      canvas.drawRect(
          Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), b * 0.75, b * 0.75),
          leafPaint);
    }

    // Pollen motes twinkling above the grass.
    final motePaint = Paint();
    for (final m in _motes) {
      final a = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 2 + m.phase));
      final x = m.x * w + sin(t * 0.5 + m.phase) * 18 - p.dx * 35;
      final y = _groundY - b * (1.5 + m.y * 7) + cos(t * 0.8 + m.phase) * 6;
      motePaint.color = const Color(0xFFFFF6A0).withValues(alpha: a);
      canvas.drawRect(
          Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), b * 0.4, b * 0.4),
          motePaint);
    }
  }

  // ---------------------------------------------------------------- build

  void _build(Size size) {
    for (final pic in [_sky, _hillsFar, _hillsNear, _trees, _ground]) {
      pic?.dispose();
    }
    _built = size;
    _b = (size.height / 85).clamp(5.0, 14.0).roundToDouble();
    _groundY = ((size.height * 0.82) / _b).round() * _b;

    final r = Random(3);
    final w = size.width + _margin * 2;
    _sky = _record((c) => _drawSky(c, size));
    _hillsFar = _record((c) => _drawHills(c, w, size.height,
        base: 0.64, amp: 0.10, freq: 0.0035, seed: 1.3, color: const Color(0xFF9CCFA6)));
    _hillsNear = _record((c) {
      _drawHills(c, w, size.height,
          base: 0.72, amp: 0.08, freq: 0.006, seed: 4.1, color: const Color(0xFF74B27C));
      // Small hazy trees on the near hills.
      var x = r.nextDouble() * 60;
      while (x < w) {
        final gy = _hillY(x, size.height, 0.72, 0.08, 0.006, 4.1);
        final scale = 0.6 + r.nextDouble() * 0.25;
        if (r.nextBool()) {
          _oak(c, x, gy, scale, r, const [Color(0xFF5E9E66), Color(0xFF4F8C58), Color(0xFF79B57E)],
              const Color(0xFF7A6A55));
        } else {
          _pine(c, x, gy, scale, r, const [Color(0xFF4C8A5C), Color(0xFF3F7A50), Color(0xFF66A070)],
              const Color(0xFF7A6A55));
        }
        x += _b * (5 + r.nextInt(7));
      }
    });
    _trees = _record((c) {
      var x = r.nextDouble() * 80;
      while (x < w) {
        final scale = 1.3 + r.nextDouble() * 0.5;
        if (r.nextDouble() < 0.6) {
          _oak(c, x, _groundY + _b, scale, r,
              const [Color(0xFF3F8F3A), Color(0xFF2F7A2E), Color(0xFF5FB04A)],
              const Color(0xFF6B4423));
        } else {
          _pine(c, x, _groundY + _b, scale, r,
              const [Color(0xFF2E6B3A), Color(0xFF245A30), Color(0xFF3E8048)],
              const Color(0xFF5A3A1E));
        }
        x += _b * (8 + r.nextInt(9)) * scale;
      }
    });
    _ground = _record((c) => _drawGround(c, w, size.height, r));
  }

  ui.Picture _record(void Function(Canvas c) draw) {
    final rec = ui.PictureRecorder();
    draw(Canvas(rec));
    return rec.endRecording();
  }

  void _drawSky(Canvas c, Size size) {
    const top = Color(0xFF5DB7F0), bottom = Color(0xFFCBEFFF);
    const bands = 12;
    final bandH = (size.height * 0.75 / bands / _b).ceil() * _b;
    final paint = Paint();
    for (var i = 0; i <= bands; i++) {
      paint.color = Color.lerp(top, bottom, i / bands)!;
      c.drawRect(Rect.fromLTWH(0, i * bandH, size.width, bandH + 1), paint);
    }
    c.drawRect(Rect.fromLTWH(0, (bands + 1) * bandH, size.width, size.height),
        paint..color = bottom);

    // Pixel sun: a stepped circle with a soft halo.
    final cx = (size.width * 0.8 / _b).round() * _b;
    final cy = (size.height * 0.16 / _b).round() * _b;
    void disc(int radius, Color color) {
      paint.color = color;
      for (var dy = -radius; dy <= radius; dy++) {
        final half = sqrt(radius * radius - dy * dy).round();
        c.drawRect(
            Rect.fromLTWH(cx - half * _b, cy + dy * _b, (half * 2 + 1) * _b, _b),
            paint);
      }
    }

    disc(9, const Color(0x22FFF4B8));
    disc(7, const Color(0x44FFF4B8));
    disc(5, const Color(0xFFFFE066));
    disc(3, const Color(0xFFFFF4B8));
  }

  double _hillY(double x, double h, double base, double amp, double freq,
      double seed) {
    final n = sin(x * freq + seed) * 0.6 + sin(x * freq * 2.3 + seed * 2) * 0.4;
    final y = h * base - (n * 0.5 + 0.5) * h * amp;
    return (y / _b).round() * _b;
  }

  void _drawHills(Canvas c, double w, double h,
      {required double base,
      required double amp,
      required double freq,
      required double seed,
      required Color color}) {
    final paint = Paint()..color = color;
    for (double x = 0; x < w; x += _b) {
      final y = _hillY(x, h, base, amp, freq, seed);
      c.drawRect(Rect.fromLTWH(x, y, _b, h - y + 40), paint);
    }
  }

  /// Round-canopy tree. [leaves] = [base, dark, highlight].
  void _oak(Canvas c, double x, double groundY, double scale, Random r,
      List<Color> leaves, Color trunk) {
    final bw = (_b * scale).roundToDouble();
    final paint = Paint();
    final trunkH = 3 + r.nextInt(3);
    final tx = (x / bw).round() * bw;
    for (var i = 0; i < trunkH; i++) {
      paint.color = i.isEven ? trunk : Color.lerp(trunk, Colors.black, 0.25)!;
      c.drawRect(Rect.fromLTWH(tx, groundY - (i + 1) * bw, bw, bw), paint);
    }
    const rows = [3, 5, 7, 7, 7, 5];
    final bottom = groundY - trunkH * bw + bw;
    final top = bottom - rows.length * bw;
    for (var ri = 0; ri < rows.length; ri++) {
      final n = rows[ri];
      for (var k = 0; k < n; k++) {
        final bx = tx - (n ~/ 2) * bw + k * bw;
        final roll = r.nextDouble();
        paint.color = (ri < 2 && k < n / 2 && roll < 0.6)
            ? leaves[2]
            : roll < 0.25
                ? leaves[1]
                : leaves[0];
        c.drawRect(Rect.fromLTWH(bx, top + ri * bw, bw, bw), paint);
      }
    }
  }

  /// Layered triangular pine. [leaves] = [base, dark, highlight].
  void _pine(Canvas c, double x, double groundY, double scale, Random r,
      List<Color> leaves, Color trunk) {
    final bw = (_b * scale).roundToDouble();
    final paint = Paint();
    final tx = (x / bw).round() * bw;
    paint.color = trunk;
    c.drawRect(Rect.fromLTWH(tx, groundY - 2 * bw, bw, 2 * bw), paint);
    const rows = [1, 3, 3, 5, 5, 7, 5, 7, 9];
    final top = groundY - 2 * bw - rows.length * bw;
    for (var ri = 0; ri < rows.length; ri++) {
      final n = rows[ri];
      for (var k = 0; k < n; k++) {
        final bx = tx - (n ~/ 2) * bw + k * bw;
        final roll = r.nextDouble();
        paint.color = k == 0
            ? leaves[2]
            : roll < 0.3
                ? leaves[1]
                : leaves[0];
        c.drawRect(Rect.fromLTWH(bx, top + ri * bw, bw, bw), paint);
      }
    }
  }

  void _drawGround(Canvas c, double w, double h, Random r) {
    final paint = Paint();
    final b = _b;
    for (double x = 0; x < w; x += b) {
      // Grass: two blocks, with the odd tuft sticking up.
      if (r.nextDouble() < 0.18) {
        paint.color = const Color(0xFF7ED957);
        c.drawRect(Rect.fromLTWH(x, _groundY - b, b, b), paint);
      }
      paint.color = r.nextDouble() < 0.2
          ? const Color(0xFF8BE063)
          : const Color(0xFF7ED957);
      c.drawRect(Rect.fromLTWH(x, _groundY, b, b), paint);
      paint.color = r.nextDouble() < 0.25
          ? const Color(0xFF4CA63A)
          : const Color(0xFF5BBF45);
      c.drawRect(Rect.fromLTWH(x, _groundY + b, b, b), paint);
      // Dirt with speckles and the odd stone.
      for (double y = _groundY + 2 * b; y < h + 40; y += b) {
        final roll = r.nextDouble();
        paint.color = roll < 0.03
            ? const Color(0xFF8E8E8E)
            : roll < 0.13
                ? const Color(0xFFA06A3A)
                : roll < 0.33
                    ? const Color(0xFF74481F)
                    : const Color(0xFF8B5A2B);
        c.drawRect(Rect.fromLTWH(x, y, b, b), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
