import 'package:material_ui/material_ui.dart';

/// Page transition: fade in while zooming from slightly large to normal,
/// with a brief bright flash at the start.
class GlitchRoute<T> extends PageRouteBuilder<T> {
  GlitchRoute(Widget page)
      : super(
          transitionDuration: const Duration(milliseconds: 650),
          reverseTransitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondary, child) {
            final curved =
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
            final flash = TweenSequence<double>([
              TweenSequenceItem(tween: Tween(begin: 0, end: 0.35), weight: 1),
              TweenSequenceItem(tween: Tween(begin: 0.35, end: 0), weight: 4),
            ]).animate(animation);
            return Stack(
              fit: StackFit.expand,
              children: [
                FadeTransition(
                  opacity: curved,
                  child: ScaleTransition(
                    scale: Tween(begin: 1.08, end: 1.0).animate(curved),
                    child: child,
                  ),
                ),
                IgnorePointer(
                  child: FadeTransition(
                    opacity: flash,
                    child: const ColoredBox(color: Color(0xFFBFFBFF)),
                  ),
                ),
              ],
            );
          },
        );
}
