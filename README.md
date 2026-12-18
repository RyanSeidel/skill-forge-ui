# forge_ui

The shared look and feel of the Skill Forge games
([Security+](../skill-forge-security-plus) and [Breach Run](../skill-forge-breach-run)):

- the Forest theme: pixel-art animated background, music and fonts
- buttons, panels, choice tiles, transitions, glitch text
- sound effects and music with fades, plus the settings dialog
- `SoundButton`: a music on/off button; `ForgeApp(soundButton: true)` floats it in the top-right of every screen
- the boot/loading screen

A game uses it by adding it to its `pubspec.yaml`:

```yaml
dependencies:
  forge_ui:
    path: ../skill-forge-ui        # while developing on this PC
  # or, once this repo is on GitHub:
  # forge_ui:
  #   git:
  #     url: https://github.com/<you>/skill-forge-ui.git
  #     ref: main
```

and importing everything with one line:

```dart
import 'package:forge_ui/forge_ui.dart';
```

Change something here and every game picks it up on its next build.
