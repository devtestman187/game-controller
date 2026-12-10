import 'dart:ui';

import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/map_drift.dart';
import 'package:party_host/src/ui/night/night_lobby_tokens.dart';

/// Polish C1: the lobby map fills the whole screen (cover fit, zoomed like the title's) behind the header, the strip and
/// the footer, and every seated token stays in the room between them at both drift extremes.
void main() {
  // The lobby's overlays, written out: the header is 64 px and the strip 120 px at the top, the footer is 84 px.
  const keep = EdgeInsets.only(top: 64 + 120, bottom: 84);
  const sizes = [Size(1280, 800), Size(1920, 1080), Size(844, 390)];

  test('the drawn map covers the whole screen at 1280x800 and 1920x1080', () {
    for (final size in const [Size(1280, 800), Size(1920, 1080)]) {
      final rect = lobbyStageRect(size, keep);
      final screen = Offset.zero & size;
      expect(rect.left, lessThanOrEqualTo(screen.left), reason: '$size left of $rect');
      expect(rect.top, lessThanOrEqualTo(screen.top), reason: '$size top of $rect');
      expect(rect.right, greaterThanOrEqualTo(screen.right), reason: '$size right of $rect');
      expect(rect.bottom, greaterThanOrEqualTo(screen.bottom), reason: '$size bottom of $rect');
    }
  });

  test('the map is zoomed 1.0 or more past a cover fit of the screen', () {
    // 1920x1080 is the design stage itself, so a cover fit of it at zoom 1 would be exactly the screen.
    final rect = lobbyStageRect(const Size(1920, 1080), keep);
    expect(rect.width, greaterThanOrEqualTo(1920));
    expect(rect.height, greaterThanOrEqualTo(1080));
  });

  test('every seated token stays in the room at both drift extremes', () {
    final room = [
      for (final size in sizes) (size: size, room: Rect.fromLTRB(0, keep.top, size.width, size.height - keep.bottom)),
    ];
    for (final entry in room) {
      for (final players in const [1, 4, 8]) {
        for (final seconds in const [15.0, 45.0]) {
          final drift = mapDriftOffset(seconds: seconds, size: entry.size, calm: false);
          for (var seat = 0; seat < players; seat++) {
            final foot = lobbyTokenFoot(entry.size, keep, seat) + drift;
            expect(
              entry.room.contains(foot),
              isTrue,
              reason: 'seat $seat of $players at ${entry.size}, t=$seconds: $foot outside ${entry.room}',
            );
          }
        }
      }
    }
  });
}
