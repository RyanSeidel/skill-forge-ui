import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ui/forge_ui.dart';

void main() {
  test('every theme has 6 boot lines and a music track', () {
    expect(GameThemes.all, isNotEmpty);
    for (final t in GameThemes.all) {
      expect(t.bootLines.length, 6, reason: t.id);
      expect(AudioService.musicTracks.containsKey(t.musicTrack), isTrue, reason: t.id);
    }
  });

  test('letter() and Stat', () {
    expect([for (var i = 0; i < 6; i++) letter(i)].join(), 'ABCDEF');
    final s = Stat()
      ..correct = 3
      ..total = 4;
    expect(s.percent, 0.75);
    expect(s.points, 30);
  });
}
