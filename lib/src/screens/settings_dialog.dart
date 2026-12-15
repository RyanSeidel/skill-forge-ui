import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../services/audio_service.dart';
import '../themes/game_theme.dart';
import '../themes/themes.dart';
import '../widgets/game_button.dart';

/// Blurred-backdrop settings panel: theme picker + volume sliders.
Future<void> showSettingsDialog(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Settings',
    barrierColor: Colors.black45,
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (context, a, b) => const _SettingsPanel(),
    transitionBuilder: (context, anim, sec, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
      return BackdropFilter(
        filter: ui.ImageFilter.blur(
            sigmaX: 8 * anim.value, sigmaY: 8 * anim.value),
        child: FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween(begin: 0.85, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel();

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    final audio = AudioService.instance;
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Material(
          type: MaterialType.transparency,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 540,
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(32),
            decoration: ShapeDecoration(
              color: t.panel,
              shape: t.buttonShape(
                  BorderSide(color: t.primary, width: t.buttonBorder + 0.5)),
              shadows: t.buttonGlow
                  ? [BoxShadow(color: t.primary.withValues(alpha: 0.35), blurRadius: 40)]
                  : [BoxShadow(color: Colors.black.withValues(alpha: 0.5), offset: const Offset(0, 8))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('SETTINGS',
                    style: t.display(size: 28, shadows: t.glow(t.primary))),
                const SizedBox(height: 26),
                // Only worth showing when there's more than one theme to pick.
                if (GameThemes.all.length > 1) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('THEME', style: t.mono(size: 16, color: t.text)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final theme in GameThemes.all)
                        _ThemeCard(theme: theme, selected: theme.id == t.id),
                    ],
                  ),
                  const SizedBox(height: 26),
                ],
                _VolumeRow(
                  label: 'MUSIC',
                  value: audio.musicVolume,
                  onChanged: audio.setMusicVolume,
                ),
                const SizedBox(height: 10),
                _VolumeRow(
                  label: 'SOUND FX',
                  value: audio.sfxVolume,
                  onChanged: audio.setSfxVolume,
                  onChangeEnd: (_) => audio.playSfx(Sfx.click),
                ),
                const SizedBox(height: 28),
                GameButton(
                  label: 'CLOSE',
                  icon: Icons.close_rounded,
                  width: 220,
                  sound: Sfx.back,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Clickable preview tile for one theme.
class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.theme, required this.selected});

  final GameTheme theme;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          AudioService.instance.playSfx(Sfx.click);
          ThemeController.select(theme);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 144,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: selected ? t.primary.withValues(alpha: 0.12) : Colors.transparent,
            border: Border.all(
              color: selected ? t.primary : t.textDim.withValues(alpha: 0.4),
              width: selected ? 2.5 : 1,
            ),
            boxShadow: selected && t.buttonGlow
                ? [BoxShadow(color: t.primary.withValues(alpha: 0.4), blurRadius: 16)]
                : null,
          ),
          child: Column(
            children: [
              Container(
                height: 70,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: theme.preview,
                  ),
                ),
                child: Text(
                  'Aa',
                  style: theme.display(
                    size: 28,
                    spacing: 1,
                    color: theme.id == 'forest' ? theme.text : theme.primary,
                    shadows: theme.glow(theme.primary),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Icon(Icons.check_rounded, size: 16, color: t.primary),
                    const SizedBox(width: 4),
                  ],
                  Text(theme.name,
                      style: t.mono(
                          size: 15, color: selected ? t.primary : t.text)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VolumeRow extends StatelessWidget {
  const _VolumeRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
  });

  final String label;
  final ValueListenable<double> value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    return ValueListenableBuilder<double>(
      valueListenable: value,
      builder: (context, v, _) => Row(
        children: [
          SizedBox(
              width: 110, child: Text(label, style: t.mono(size: 16, color: t.text))),
          Expanded(
            child: Slider(value: v, onChanged: onChanged, onChangeEnd: onChangeEnd),
          ),
          SizedBox(
            width: 44,
            child: Text('${(v * 100).round()}',
                textAlign: TextAlign.right, style: t.mono(size: 16)),
          ),
        ],
      ),
    );
  }
}
