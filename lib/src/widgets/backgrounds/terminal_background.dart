import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'scene.dart';

const _green = Color(0xFF33FF66);
const _amber = Color(0xFFE6FF5C);

/// Hacker terminal background: two layers of green code rain on black,
/// plus a live "security ops" terminal log in the corner.
class TerminalBackground extends StatelessWidget {
  const TerminalBackground({super.key});

  @override
  Widget build(BuildContext context) => SceneTicker(
        painter: (repaint, time, pointer) =>
            _TerminalPainter(repaint, time, pointer),
      );
}

/// Cheap deterministic pseudo-random number in 0..1 for column [i].
double _hash(int i, int salt) {
  var x = (i * 73856093) ^ (salt * 19349663);
  x = (x ^ (x >> 13)) & 0x7fffffff;
  x = (x * 1103515245 + 12345) & 0x7fffffff;
  return (x % 100000) / 100000;
}

class _TerminalPainter extends CustomPainter {
  _TerminalPainter(Listenable repaint, this.time, this.pointer)
      : super(repaint: repaint);

  final double Function() time;
  final Offset Function() pointer;

  static const _glyphs = '0123456789ABCDEF<>/\\{}[]#\$%&*+=;:?!';
  static const _levels = 7;
  static final Map<int, TextPainter> _glyphCache = {};
  static final Map<int, TextPainter> _logCache = {};

  static const _log = [
    r'$ nmap -sV 10.0.4.17',
    'PORT     STATE  SERVICE',
    '22/tcp   open   ssh',
    '443/tcp  open   https',
    r'$ tail -f /var/log/auth.log',
    'Failed password for root from 203.0.113.9',
    'Failed password for root from 203.0.113.9',
    '[!] brute force pattern detected',
    r'$ iptables -A INPUT -s 203.0.113.9 -j DROP',
    '[+] firewall rule applied',
    r'$ sha256sum update.bin',
    '9f2c41e0...d07be1a4  update.bin',
    '[+] hash matches vendor signature',
    r'$ openssl s_client -connect portal:443',
    'Protocol: TLSv1.3  Cipher: AES_256_GCM_SHA384',
    r'$ grep -i "powershell -enc" edr.log',
    '[!] alert: encoded command on WS-042',
    '[+] host WS-042 isolated',
    r'$ gpg --verify release.sig',
    '[+] good signature',
    r'$ ./mfa_audit.sh --users all',
    '[!] 3 accounts without MFA',
    '[+] tickets opened for remediation',
  ];

  static TextPainter _glyph(int g, int level, bool small) {
    final key = (g * _levels + level) * 2 + (small ? 1 : 0);
    return _glyphCache.putIfAbsent(key, () {
      final base = level == 0
          ? const Color(0xFFE0FFE8)
          : _green.withValues(alpha: 0.95 - level * 0.13);
      final color = small ? base.withValues(alpha: base.a * 0.45) : base;
      return TextPainter(
        text: TextSpan(
          text: _glyphs[g],
          style: TextStyle(
            color: color,
            fontSize: small ? 12 : 17,
            fontFamily: 'Consolas',
            fontFamilyFallback: const ['Courier New', 'monospace'],
            fontWeight: FontWeight.w700,
            shadows: level == 0 && !small
                ? const [Shadow(color: _green, blurRadius: 8)]
                : null,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    });
  }

  static TextStyle _logStyle(String line) => TextStyle(
        color: line.startsWith('[!]')
            ? _amber.withValues(alpha: 0.85)
            : line.startsWith(r'$')
                ? _green.withValues(alpha: 0.9)
                : _green.withValues(alpha: 0.55),
        fontSize: 13,
        fontFamily: 'Consolas',
        fontFamilyFallback: const ['Courier New', 'monospace'],
      );

  @override
  void paint(Canvas canvas, Size size) {
    final t = time();
    final p = pointer();

    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.black);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.radial(size.center(Offset.zero),
            size.longestSide * 0.55, [
          _green.withValues(alpha: 0.07),
          _green.withValues(alpha: 0),
        ]),
    );

    _rain(canvas, size, t, p, small: true);
    _rain(canvas, size, t, p, small: false);
    if (size.width >= 1100) _terminalLog(canvas, size, t);
  }

  void _rain(Canvas canvas, Size size, double t, Offset p,
      {required bool small}) {
    final cellW = small ? 16.0 : 24.0;
    final cellH = small ? 15.0 : 21.0;
    final depth = small ? 0.35 : 1.0;
    final salt = small ? 1 : 2;
    final cols = (size.width / cellW).ceil() + 2;
    final flick = (t * 10).floor();
    final n = _glyphs.length;

    for (var i = 0; i < cols; i++) {
      if (_hash(i, salt + 10) < (small ? 0.55 : 0.35)) continue;
      final speed = (70 + _hash(i, salt + 20) * 170) * (small ? 0.55 : 1);
      final length = 8 + (_hash(i, salt + 30) * 22).floor();
      final phase = _hash(i, salt + 40) * 4000;
      final seed = (_hash(i, salt + 50) * 997).floor();
      final x = i * cellW - p.dx * 20 * depth;
      final span = size.height + length * cellH;
      final head = (phase + t * speed) % span;
      for (var k = 0; k < length; k++) {
        final y = head - k * cellH - p.dy * 8 * depth;
        if (y < -cellH || y > size.height) continue;
        final level = k == 0 ? 0 : min(_levels - 1, 1 + (k * 6 ~/ length));
        final swap = (k * 3 + seed + flick) % 7 == 0 ? flick : 0;
        final g = (seed + k * 7 + swap) % n;
        _glyph(g, level, small).paint(canvas, Offset(x, y));
      }
    }
  }

  void _terminalLog(Canvas canvas, Size size, double t) {
    const visible = 11;
    const lineH = 19.0;
    const step = 1.1;
    const boxW = 430.0;
    const boxH = visible * lineH + 44;
    final box = Rect.fromLTWH(28, size.height - boxH - 60, boxW, boxH);

    canvas.drawRect(box, Paint()..color = Colors.black.withValues(alpha: 0.78));
    canvas.drawRect(
      box,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = _green.withValues(alpha: 0.45),
    );
    canvas.drawRect(Rect.fromLTWH(box.left, box.top, boxW, 22),
        Paint()..color = _green.withValues(alpha: 0.16));
    _logCache
        .putIfAbsent(
          -1,
          () => TextPainter(
            text: TextSpan(
                text: 'root@skillforge: ~/ops',
                style: _logStyle(r'$').copyWith(fontSize: 12)),
            textDirection: TextDirection.ltr,
          )..layout(),
        )
        .paint(canvas, Offset(box.left + 10, box.top + 4));

    final count = (t / step).floor();
    final frac = (t % step) / step;
    for (var j = 0; j < visible; j++) {
      final idx = count - (visible - 1) + j;
      if (idx < 0) continue;
      final li = idx % _log.length;
      final line = _log[li];
      final pos = Offset(box.left + 12, box.top + 30 + j * lineH);
      if (j == visible - 1) {
        final chars = (frac * 1.8 * line.length).clamp(0, line.length).floor();
        final cursor = (t * 2.5).floor().isEven ? '█' : ' ';
        TextPainter(
          text: TextSpan(
              text: line.substring(0, chars) + cursor, style: _logStyle(line)),
          textDirection: TextDirection.ltr,
        )
          ..layout()
          ..paint(canvas, pos);
      } else {
        _logCache
            .putIfAbsent(
              li,
              () => TextPainter(
                text: TextSpan(text: line, style: _logStyle(line)),
                textDirection: TextDirection.ltr,
              )..layout(),
            )
            .paint(canvas, pos);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
