import 'package:material_ui/material_ui.dart';

import '../themes/game_theme.dart';

/// Page transition: fade in while zooming from slightly large to normal,
/// with a brief flash tinted by the theme.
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
            final flashColor =
                Color.lerp(context.gt.primary, Colors.white, 0.7)!;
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
                    child: ColoredBox(color: flashColor),
                  ),
                ),
              ],
            );
          },
        );
}
