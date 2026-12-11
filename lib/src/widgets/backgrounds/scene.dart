import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../parallax.dart';

typedef ScenePainterBuilder = CustomPainter Function(
  Listenable repaint,
  double Function() time,
  Offset Function() pointer,
);

/// Shared engine for animated backgrounds: runs a ticker, tracks elapsed
/// time and a smoothed pointer, and repaints the painter every frame.
class SceneTicker extends StatefulWidget {
  const SceneTicker({super.key, required this.painter});

  /// Called once; the painter it returns lives as long as the widget.
  final ScenePainterBuilder painter;

  @override
  State<SceneTicker> createState() => _SceneTickerState();
}

class _SceneTickerState extends State<SceneTicker>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _frame = ValueNotifier<int>(0);
  double _time = 0;
  Offset _pointer = Offset.zero;
  late final CustomPainter _painter =
      widget.painter(_frame, () => _time, () => _pointer);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _time = elapsed.inMicroseconds / 1e6;
      _pointer = Offset.lerp(_pointer, Parallax.target.value, 0.05)!;
      _frame.value++;
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(size: Size.infinite, painter: _painter),
    );
  }
}
