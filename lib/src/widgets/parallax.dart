import 'package:material_ui/material_ui.dart';

/// Global pointer position, normalized to -1..1 on each axis.
/// Updated by [PointerTracker] and used by backgrounds for parallax.
class Parallax {
  static final ValueNotifier<Offset> target = ValueNotifier(Offset.zero);
}

/// Wraps the app so every screen can do mouse parallax.
class PointerTracker extends StatelessWidget {
  const PointerTracker({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    void update(Offset pos) {
      final s = MediaQuery.sizeOf(context);
      if (s.isEmpty) return;
      Parallax.target.value =
          Offset(pos.dx / s.width * 2 - 1, pos.dy / s.height * 2 - 1);
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerHover: (e) => update(e.position),
      onPointerMove: (e) => update(e.position),
      child: child,
    );
  }
}
