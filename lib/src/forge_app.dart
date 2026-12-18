import 'package:material_ui/material_ui.dart';

import 'themes/game_theme.dart';
import 'themes/themes.dart';
import 'widgets/parallax.dart';
import 'widgets/sound_button.dart';

/// The app shell every Skill Forge game runs in: switches theme live when the
/// player changes it in Settings, and tracks the pointer for the parallax backgrounds.
class ForgeApp extends StatelessWidget {
  const ForgeApp({super.key, required this.title, required this.home, this.soundButton = false});

  /// Window/tab title.
  final String title;
  final Widget home;

  /// Float a music on/off button in the top-right corner of every screen.
  final bool soundButton;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<GameTheme>(
      valueListenable: ThemeController.current,
      builder: (context, theme, _) => MaterialApp(
        title: title,
        debugShowCheckedModeBanner: false,
        theme: theme.materialTheme(),
        builder: (context, child) => GameThemeScope(
          notifier: ThemeController.current,
          child: PointerTracker(
            child: soundButton
                ? Stack(children: [
                    child!,
                    const Positioned(top: 10, right: 10, child: SoundButton()),
                  ])
                : child!,
          ),
        ),
        home: home,
      ),
    );
  }
}
