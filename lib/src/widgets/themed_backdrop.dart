import 'package:material_ui/material_ui.dart';

import '../themes/game_theme.dart';

Widget _fill(Widget? current, List<Widget> previous) => Stack(
      fit: StackFit.expand,
      children: [...previous, ?current],
    );

/// The current theme's animated background. Crossfades when the theme
/// changes. [dim] darkens it (0 = full brightness, 1 = mostly dark).
class ThemedBackground extends StatelessWidget {
  const ThemedBackground({super.key, this.dim = 0});
  final double dim;

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 700),
          layoutBuilder: _fill,
          child: KeyedSubtree(key: ValueKey(t.id), child: t.background()),
        ),
        IgnorePointer(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: dim),
            duration: const Duration(milliseconds: 600),
            builder: (context, v, _) =>
                ColoredBox(color: Colors.black.withValues(alpha: v * 0.6)),
          ),
        ),
      ],
    );
  }
}

/// The current theme's overlay (scanlines, flicker, vignette).
class ThemedOverlay extends StatelessWidget {
  const ThemedOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    return IgnorePointer(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 700),
        layoutBuilder: _fill,
        child: KeyedSubtree(key: ValueKey(t.id), child: t.overlay()),
      ),
    );
  }
}
