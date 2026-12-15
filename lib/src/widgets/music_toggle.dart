import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../services/audio_service.dart';
import '../themes/game_theme.dart';

/// Animated equalizer bars + track name. Click to mute/unmute the music.
class MusicToggle extends StatefulWidget {
  const MusicToggle({super.key});

  @override
  State<MusicToggle> createState() => _MusicToggleState();
}

class _MusicToggleState extends State<MusicToggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.gt;
    final audio = AudioService.instance;
    return ValueListenableBuilder<double>(
      valueListenable: audio.musicVolume,
      builder: (context, vol, _) {
        final muted = vol == 0;
        final color = muted ? t.textDim : t.primary;
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () {
              audio.toggleMute();
              audio.playSfx(Sfx.click);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              color: t.buttonGlow ? null : t.panel,
              child: Row(
                children: [
                  SizedBox(
                    height: 20,
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, _) => Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < 5; i++)
                            Container(
                              width: 3,
                              margin: const EdgeInsets.only(right: 3),
                              height: muted
                                  ? 3
                                  : 4 +
                                      16 *
                                          sin(_c.value * 2 * pi * (i.isEven ? 2 : 3) +
                                                  i * 1.3)
                                              .abs(),
                              color: color,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    muted ? 'MUSIC OFF' : 'NOW PLAYING  //  ${t.musicName.toUpperCase()}',
                    style: t.mono(size: 13, color: color),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
