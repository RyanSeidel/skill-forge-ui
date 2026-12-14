import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../services/audio_service.dart';
import '../themes/game_theme.dart';

/// Menu button styled by the current theme:
/// neon = cut corners + glow, terminal = inverted green block,
/// forest = chunky pixel frame with a hard shadow.
/// Grows on hover/keyboard selection and plays hover and click sounds.
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.selected = false,
    this.onHover,
    this.color,
    this.width = 380,
    this.sound = Sfx.click,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onHover;

  /// Accent color; defaults to the theme's primary color.
  final Color? color;
  final double width;
  final Sfx sound;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _hover = false;
  bool _pressed = false;

  bool get _active => widget.selected || _hover;

  Future<void> _press() async {
    AudioService.instance.playSfx(widget.sound);
    setState(() => _pressed = true);
    await Future<void>.delayed(const Duration(milliseconds: 110));
    if (!mounted) return;
    setState(() => _pressed = false);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    final c = widget.color ?? t.primary;
    final active = _active;
    final inverted = active && t.invertSelected;

    final fg = inverted
        ? t.bg
        : active
            ? Colors.white
            : t.text.withValues(alpha: 0.88);
    final fill = _pressed
        ? c.withValues(alpha: 0.5)
        : inverted
            ? c
            : active
                ? Color.alphaBlend(c.withValues(alpha: 0.18), t.panel)
                : t.panel;
    final border = active ? (t.selectedBorder ?? c) : c.withValues(alpha: 0.35);
    final shadows = t.buttonGlow
        ? (active
            ? [BoxShadow(color: c.withValues(alpha: 0.5), blurRadius: 26, spreadRadius: 1)]
            : const <BoxShadow>[])
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              offset: Offset(0, active ? 7 : 4),
            ),
          ];

    Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: active ? 1 : 0,
          child: Text(t.selectPrefix,
              style: t.display(size: 14, color: inverted ? t.bg : border, spacing: 0)),
        ),
        if (widget.icon != null) ...[
          Icon(widget.icon,
              size: 20, color: active ? fg : c.withValues(alpha: 0.85)),
          const SizedBox(width: 14),
        ],
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              widget.label,
              maxLines: 1,
              style: t.display(
                size: 17,
                spacing: t.buttonSpacing,
                color: fg,
                shadows: active && !inverted ? t.glow(c, strength: 0.8) : null,
              ),
            ),
          ),
        ),
      ],
    );

    if (active && t.buttonGlow) {
      content = content.animate(onPlay: (ctl) => ctl.repeat()).shimmer(
          duration: 1400.ms,
          delay: 300.ms,
          color: Colors.white.withValues(alpha: 0.6));
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        setState(() => _hover = true);
        if (!widget.selected) AudioService.instance.playSfx(Sfx.hover);
        widget.onHover?.call();
      },
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: _press,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : (active ? 1.05 : 1.0),
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: widget.width,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: ShapeDecoration(
              color: fill,
              shape: t.buttonShape(BorderSide(
                color: border,
                width: active ? t.buttonBorder + 0.5 : t.buttonBorder,
              )),
              shadows: shadows,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}
