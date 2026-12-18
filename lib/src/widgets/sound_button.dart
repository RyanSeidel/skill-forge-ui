import 'package:material_ui/material_ui.dart';

import '../services/audio_service.dart';
import '../themes/game_theme.dart';

/// A small music on/off button. ForgeApp can float it over every screen
/// (`soundButton: true`), so the player can mute or unmute mid-game.
/// The choice is saved like the volume slider in Settings.
class SoundButton extends StatefulWidget {
  const SoundButton({super.key});

  @override
  State<SoundButton> createState() => _SoundButtonState();
}

class _SoundButtonState extends State<SoundButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    final audio = AudioService.instance;
    return ValueListenableBuilder<double>(
      valueListenable: audio.musicVolume,
      builder: (context, vol, _) {
        final muted = vol == 0;
        final color = muted ? t.textDim : t.primary;
        return Semantics(
          button: true,
          label: muted ? 'Music off. Turn music on' : 'Music on. Mute music',
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hover = true),
            onExit: (_) => setState(() => _hover = false),
            child: GestureDetector(
              onTap: () {
                audio.toggleMute();
                audio.playSfx(Sfx.click);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: t.panel.withValues(alpha: 0.92),
                  border: Border.all(color: _hover ? t.primary : color.withValues(alpha: 0.6), width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(muted ? Icons.music_off_rounded : Icons.music_note_rounded, size: 18, color: color),
                    if (_hover) ...[
                      const SizedBox(width: 6),
                      Text(muted ? 'MUSIC OFF' : 'MUSIC ON', style: t.mono(size: 12, color: color)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
