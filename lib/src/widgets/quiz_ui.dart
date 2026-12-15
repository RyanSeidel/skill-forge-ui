import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/audio_service.dart';
import '../themes/game_theme.dart';
import 'game_button.dart';
import 'themed_backdrop.dart';

/// Frame shared by the quiz screens: themed background, scrollable centred
/// content, a hint in the corner, the theme overlay, and Esc to go back.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.child,
    required this.onBack,
    this.hint = 'ESC  BACK',
    this.onKey,
    this.maxWidth = 980,
    this.dim = 0.45,
  });

  final Widget child;
  final VoidCallback onBack;
  final String hint;
  final KeyEventResult Function(KeyEvent e)? onKey;
  final double maxWidth;
  final double dim;

  @override
  State<GameScreen> createState() => GameScreenState();
}

class GameScreenState extends State<GameScreen> {
  final focus = FocusNode();

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) {
      widget.onBack();
      return KeyEventResult.handled;
    }
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    return widget.onKey?.call(e) ?? KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    return Scaffold(
      body: Focus(
        focusNode: focus,
        autofocus: true,
        onKeyEvent: _key,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ThemedBackground(dim: widget.dim),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 56),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: widget.maxWidth),
                    child: widget.child,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 24,
              bottom: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                color: t.buttonGlow ? null : t.panel,
                child: Text(widget.hint, style: t.mono(size: 13, color: t.textDim)),
              ),
            ),
            const ThemedOverlay(),
          ],
        ),
      ),
    );
  }
}

/// Themed box: the theme's panel colour, button shape and shadow.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.color,
    this.width,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    final c = color ?? t.primary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: width,
      padding: padding,
      decoration: ShapeDecoration(
        color: t.panel,
        shape: t.buttonShape(BorderSide(color: c.withValues(alpha: 0.6), width: t.buttonBorder)),
        shadows: t.buttonGlow
            ? [BoxShadow(color: c.withValues(alpha: 0.18), blurRadius: 24)]
            : [BoxShadow(color: Colors.black.withValues(alpha: 0.45), offset: const Offset(0, 6))],
      ),
      child: child,
    );
  }
}

/// Big screen heading in the display font.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.text, {super.key, this.sub});
  final String text;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    return Column(
      children: [
        Text(text,
            textAlign: TextAlign.center,
            style: t.display(size: 38, spacing: 5, shadows: t.glow(t.primary, strength: 0.8))),
        if (sub != null) ...[
          const SizedBox(height: 6),
          Text(sub!,
              textAlign: TextAlign.center,
              style: t.mono(size: 15, color: t.subtitleColor)
                  .copyWith(letterSpacing: 3, shadows: t.glow(t.bg, strength: 0.6))),
        ],
      ],
    );
  }
}

/// Small label above a group of controls.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text.toUpperCase(),
          style: t.mono(size: 15, color: color ?? t.primary).copyWith(letterSpacing: 2)),
    );
  }
}

/// Little outlined tag (keywords, objective numbers).
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color, this.filled = false});
  final String text;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    final c = color ?? t.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: filled ? c.withValues(alpha: 0.2) : null,
        border: Border.all(color: c.withValues(alpha: 0.8), width: 1.2),
      ),
      child: Text(text, style: t.mono(size: 14, color: c)),
    );
  }
}

enum ChoiceState { normal, selected, correct, missed, dim }

/// One answer choice: letter box + text. Colours follow [state].
class ChoiceTile extends StatefulWidget {
  const ChoiceTile({
    super.key,
    required this.index,
    required this.text,
    this.state = ChoiceState.normal,
    this.onTap,
    this.note,
    this.dense = false,
  });

  final int index;
  final String text;
  final ChoiceState state;
  final VoidCallback? onTap;

  /// Small label on the right, e.g. "YOUR ANSWER".
  final String? note;

  /// Tighter padding and text, so 6 choices fit under a long question.
  final bool dense;

  @override
  State<ChoiceTile> createState() => _ChoiceTileState();
}

class _ChoiceTileState extends State<ChoiceTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    final s = widget.state;
    final accent = switch (s) {
      ChoiceState.correct => t.good,
      ChoiceState.missed => t.miss,
      ChoiceState.selected => t.selectedBorder ?? t.primary,
      _ => t.primary,
    };
    final strong = s == ChoiceState.selected || s == ChoiceState.correct || s == ChoiceState.missed;
    final hot = strong || (_hover && widget.onTap != null);
    final invert = s == ChoiceState.selected && t.invertSelected;
    final fill = invert
        ? accent
        : strong
            ? Color.alphaBlend(accent.withValues(alpha: 0.2), t.panel)
            : hot
                ? Color.alphaBlend(accent.withValues(alpha: 0.08), t.panel)
                : t.panel;
    final fg = invert ? t.bg : (s == ChoiceState.dim ? t.textDim : t.text);
    final icon = switch (s) {
      ChoiceState.correct => Icons.check_rounded,
      ChoiceState.missed => Icons.close_rounded,
      _ => null,
    };

    final tile = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: widget.dense ? 7 : 12),
      decoration: ShapeDecoration(
        color: fill,
        shape: t.buttonShape(BorderSide(
          color: hot ? accent : accent.withValues(alpha: 0.3),
          width: hot ? t.buttonBorder + 0.5 : t.buttonBorder,
        )),
        shadows: hot && t.buttonGlow
            ? [BoxShadow(color: accent.withValues(alpha: 0.35), blurRadius: 18)]
            : t.buttonGlow
                ? const []
                : [BoxShadow(color: Colors.black.withValues(alpha: 0.4), offset: Offset(0, hot ? 5 : 3))],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: invert ? t.bg : (strong ? accent : Colors.transparent),
              border: Border.all(color: invert ? t.bg : accent, width: 1.5),
            ),
            child: icon != null
                ? Icon(icon, size: 20, color: t.bg)
                : Text(letter(widget.index),
                    style: t.display(
                        size: 15, spacing: 0, color: invert ? accent : (strong ? t.bg : accent))),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(widget.text, style: t.body(size: widget.dense ? 17 : 18, color: fg))),
          if (widget.note != null) ...[
            const SizedBox(width: 12),
            Text(widget.note!, style: t.mono(size: 13, color: invert ? t.bg : accent)),
          ],
        ],
      ),
    );

    if (widget.onTap == null) return tile;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () {
          AudioService.instance.playSfx(Sfx.blip);
          widget.onTap!();
        },
        child: AnimatedScale(
          scale: _hover ? 1.012 : 1,
          duration: const Duration(milliseconds: 140),
          child: tile,
        ),
      ),
    );
  }
}

/// Small toggle button for setup options (test length, domains, timer).
class OptionChip extends StatefulWidget {
  const OptionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.enabled = true,
    this.expand = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;
  final bool expand;

  @override
  State<OptionChip> createState() => _OptionChipState();
}

class _OptionChipState extends State<OptionChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    final sel = widget.selected;
    final c = t.selectedBorder ?? t.primary;
    final invert = sel && t.invertSelected;
    final chip = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: ShapeDecoration(
        color: invert
            ? c
            : sel
                ? Color.alphaBlend(c.withValues(alpha: 0.22), t.panel)
                : t.panel,
        shape: t.buttonShape(BorderSide(
          color: sel || _hover ? c : t.primary.withValues(alpha: 0.3),
          width: sel ? t.buttonBorder + 0.5 : t.buttonBorder,
        )),
        shadows: sel && t.buttonGlow ? [BoxShadow(color: c.withValues(alpha: 0.35), blurRadius: 14)] : null,
      ),
      child: Row(
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Icon(sel ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
              size: 18, color: invert ? t.bg : (sel ? c : t.textDim)),
          const SizedBox(width: 10),
          Flexible(
            child: Text(widget.label,
                style: t.body(size: 16, weight: FontWeight.w700, color: invert ? t.bg : t.text)),
          ),
        ],
      ),
    );
    if (!widget.enabled) return Opacity(opacity: 0.35, child: chip);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: () {
          AudioService.instance.playSfx(Sfx.blip);
          widget.onTap();
        },
        child: chip,
      ),
    );
  }
}

/// Labelled horizontal bar that fills in when it appears.
class StatBar extends StatelessWidget {
  const StatBar({
    super.key,
    required this.label,
    required this.value,
    required this.trailing,
    required this.color,
    this.delay = Duration.zero,
  });

  final String label;
  final double value;
  final String trailing;
  final Color color;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: t.body(size: 16, weight: FontWeight.w600))),
              Text(trailing, style: t.mono(size: 15, color: color)),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 12,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              border: Border.all(color: color.withValues(alpha: 0.35)),
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0).toDouble()),
              duration: const Duration(milliseconds: 900) + delay,
              curve: Interval(
                delay.inMilliseconds / (900 + delay.inMilliseconds),
                1,
                curve: Curves.easeOutCubic,
              ),
              builder: (context, v, _) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v,
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    boxShadow: t.buttonGlow
                        ? [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 10)]
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Wrap of buttons that drops to one column on narrow screens.
class ButtonRow extends StatelessWidget {
  const ButtonRow({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 16,
        runSpacing: 14,
        children: children,
      );
}

/// Themed confirm / info dialog. Returns the value of the button pressed,
/// or null when dismissed.
Future<T?> showGameDialog<T>(
  BuildContext context, {
  required String title,
  required String message,
  required List<(String label, T value, IconData icon)> actions,
  Color? color,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: title,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, a, b) {
      final t = context.gt;
      final c = color ?? t.primary;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Material(
            type: MaterialType.transparency,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Panel(
                color: c,
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title,
                        textAlign: TextAlign.center,
                        style: t.display(size: 24, color: c, shadows: t.glow(c, strength: 0.7))),
                    const SizedBox(height: 16),
                    Text(message, textAlign: TextAlign.center, style: t.body(size: 18)),
                    const SizedBox(height: 26),
                    ButtonRow(children: [
                      for (final (i, (label, value, icon)) in actions.indexed)
                        GameButton(
                          label: label,
                          icon: icon,
                          width: 230,
                          selected: i == actions.length - 1,
                          sound: i == actions.length - 1 ? Sfx.click : Sfx.back,
                          onPressed: () => Navigator.of(context).pop(value),
                        ),
                    ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, anim, sec, child) => BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 6 * anim.value, sigmaY: 6 * anim.value),
      child: FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween(begin: 0.9, end: 1.0)
              .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack)),
          child: child,
        ),
      ),
    ),
  );
}

/// A, B, C ... for choice index 0, 1, 2 ...
String letter(int i) => String.fromCharCode(65 + i);
