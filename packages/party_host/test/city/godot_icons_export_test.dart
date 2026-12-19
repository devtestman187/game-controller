import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_face.dart';

import '../support/godot_icons_art.dart';
import '../support/toy_fonts.dart';

/// The small pictures Godot's map-home overlay draws (faces, crown, star, bolt, check), painted from the 2D art.
/// Without the environment variable [_folderVariable] nothing is written; the tests only check the pictures. With it
/// naming a folder, the atlas (`icons.png`), its table (`icons.json`) and a contact sheet (`contact.png`) go there.
const _folderVariable = 'GODOT_ICONS_DIR';

final _folder = Platform.environment[_folderVariable];

int _alphaAt(Uint8List px, int width, int x, int y) => px[(y * width + x) * 4 + 3];

/// How many pixels are not clear.
int _painted(Uint8List px) {
  var n = 0;
  for (var i = 3; i < px.length; i += 4) {
    if (px[i] > 0) n++;
  }
  return n;
}

/// The smallest empty border (in px) the picture leaves on any side.
int _margin(Uint8List px, int width, int height) {
  var minX = width, minY = height, maxX = -1, maxY = -1;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      if (_alphaAt(px, width, x, y) == 0) continue;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
  }
  if (maxX < 0) return 0;
  return [minX, minY, width - 1 - maxX, height - 1 - maxY].reduce((a, b) => a < b ? a : b);
}

/// The share of the not-clear pixels that are gold (the 2D gold FFD23F, lit or shaded by the fallback body).
double _goldShare(Uint8List px) {
  var gold = 0, all = 0;
  for (var i = 0; i < px.length; i += 4) {
    if (px[i + 3] == 0) continue;
    all++;
    final r = px[i], g = px[i + 1], b = px[i + 2];
    // Gold FFD23F lit toward white at the top and shaded toward black at the foot, never ink (blue is highest in ink).
    if (r > 0xA0 && g > 0x78 && b < 0xB0 && r >= g && r - b > 0x50) gold++;
  }
  return all == 0 ? 0 : gold / all;
}

/// The number of pixels in a 256 px comparison picture.
const _pixels256 = 256 * 256;

/// How many of the pixels differ by more than 24 levels in any channel.
int _differingPixels(Uint8List a, Uint8List b) {
  var n = 0;
  for (var i = 0; i < a.length; i += 4) {
    for (var k = 0; k < 4; k++) {
      if ((a[i + k] - b[i + k]).abs() > 24) {
        n++;
        break;
      }
    }
  }
  return n;
}

void main() {
  setUpAll(loadLookFonts);

  late List<GodotIcon> icons;
  late Map<String, Uint8List> pixels;

  Future<void> build({double crownOutline = crownOutlinePx}) async {
    icons = await buildIcons(crownOutline: crownOutline);
    pixels = {for (final i in icons) i.name: await straightRgba(i.image)};
  }

  setUpAll(build);

  test('there is one face for every seat and color, and the crown, star, bolt and check', () {
    expect(icons.length, 8 * 6 + 4);
    expect(icons.map((i) => i.name).toSet().length, icons.length);
    expect(icons.map((i) => i.name), containsAll(['crown', 'star', 'bolt', 'check', 'face_s0_c0', 'face_s7_c5']));
    expect(icons.every((i) => i.image.width == 256), isTrue, reason: 'sharp at 256 px');
    expect(icons.firstWhere((i) => i.name == 'crown').image.height, 184);
  });

  test('each picture paints something: at least 8% of its cell is not clear', () {
    for (final i in icons) {
      final share = _painted(pixels[i.name]!) / (i.image.width * i.image.height);
      expect(share, greaterThan(0.08), reason: '${i.name} is blank or nearly');
    }
  });

  test('every face differs from every other face', () {
    final faces = icons.where((i) => i.name.startsWith('face_')).toList();
    final seen = <String, String>{};
    for (final f in faces) {
      final key = pixels[f.name]!.join(',').hashCode.toString() + pixels[f.name]!.length.toString();
      final same = seen[key];
      if (same != null) {
        expect(pixels[f.name], isNot(equals(pixels[same])), reason: '${f.name} equals $same');
      }
      seen[key] = f.name;
    }
    // Same color, different seats must differ (accessory, ring, number), and same seat, different colors must differ.
    for (var c = 0; c < 6; c++) {
      for (var a = 0; a < 8; a++) {
        for (var b = a + 1; b < 8; b++) {
          expect(pixels[faceName(a, c)], isNot(equals(pixels[faceName(b, c)])), reason: 'seats $a and $b, color $c');
        }
      }
    }
    for (var s = 0; s < 8; s++) {
      for (var a = 0; a < 6; a++) {
        for (var b = a + 1; b < 6; b++) {
          expect(pixels[faceName(s, a)], isNot(equals(pixels[faceName(s, b)])), reason: 'seat $s, colors $a and $b');
        }
      }
    }
  });

  test('a face has no number badge: the clear ground where the badge disc sat stays clear', () {
    // The head is 46 / 2 / 1.26 = 18.25 reference px in radius, 240 / 46 px per reference px, centered in the 256 cell.
    // The badge disc sat 0.8 radii right and down of the head's center with a radius of 0.4; the probe is 0.3 radii
    // below its center, inside the disc and outside the head, the ring and every accessory.
    const radiusPx = 46 / 2 / 1.26 * 240 / 46;
    const x = 128 + 0.8 * radiusPx;
    const y = 128 + 1.1 * radiusPx;
    for (var seat = 0; seat < 8; seat++) {
      final alpha = _alphaAt(pixels[faceName(seat, 0)]!, 256, x.round(), y.round());
      expect(alpha, 0, reason: 'seat $seat: the badge disc is painted at ${x.round()}, ${y.round()}');
    }
  });

  test('every picture leaves 4 px of clear ground all round', () {
    for (final i in icons) {
      expect(_margin(pixels[i.name]!, i.image.width, i.image.height), greaterThanOrEqualTo(4), reason: i.name);
    }
  });

  test('straight alpha, no fringe: every edge pixel has the color of a solid pixel next to it, not white or black', () {
    for (final i in icons) {
      final px = pixels[i.name]!;
      final w = i.image.width, h = i.image.height;
      var bad = 0;
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final p = (y * w + x) * 4;
          final a = px[p + 3];
          // Under 16/255 the 8 bits cannot hold the color; the pixel cannot be seen.
          if (a < 16 || a == 255) continue;
          // The badge's sticker shadow is ink at 35%: faint by design, and ink-colored.
          var near = (px[p] - 0x1E).abs() <= 48 && (px[p + 1] - 0x16).abs() <= 48 && (px[p + 2] - 0x46).abs() <= 48;
          for (var dy = -3; dy <= 3 && !near; dy++) {
            for (var dx = -3; dx <= 3 && !near; dx++) {
              final nx = x + dx, ny = y + dy;
              if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
              final q = (ny * w + nx) * 4;
              if (px[q + 3] != 255) continue;
              near =
                  (px[p] - px[q]).abs() <= 48 &&
                  (px[p + 1] - px[q + 1]).abs() <= 48 &&
                  (px[p + 2] - px[q + 2]).abs() <= 48;
            }
          }
          if (!near) bad++;
        }
      }
      expect(bad, 0, reason: '${i.name} has $bad edge pixels whose color matches no solid pixel beside them');
    }
  });

  test('the crown is mostly gold: its thin outline leaves the gold most of it', () {
    final share = _goldShare(pixels['crown']!);
    expect(share, greaterThan(0.7), reason: 'gold share $share');
  });

  test('the crown has the shape of NightCrown: three peaks, flat at the foot, 0.7 as high as wide', () {
    final px = pixels['crown']!;
    // The foot row (a little above the bottom edge of the shape) is solid across, the top row only at the middle peak.
    var footRun = 0, topRun = 0;
    for (var x = 0; x < 256; x++) {
      if (_alphaAt(px, 256, x, 184 - 14) > 200) footRun++;
      if (_alphaAt(px, 256, x, 14) > 200) topRun++;
    }
    expect(footRun, greaterThan(200));
    expect(topRun, inInclusiveRange(1, 40));
  });

  test('the atlas holds every picture exactly where its table says', () async {
    final atlas = await packAtlas(icons);
    final atlasPx = await straightRgba(atlas.image);
    expect(atlas.table.keys.toSet(), icons.map((i) => i.name).toSet());
    for (final i in icons) {
      final r = atlas.table[i.name]!;
      expect(r[2], i.image.width);
      expect(r[3], i.image.height);
      expect(r[0] + r[2], lessThanOrEqualTo(atlas.image.width));
      expect(r[1] + r[3], lessThanOrEqualTo(atlas.image.height));
      final px = pixels[i.name]!;
      var differs = 0;
      for (var y = 0; y < r[3]; y++) {
        for (var x = 0; x < r[2]; x++) {
          final from = (y * r[2] + x) * 4;
          final to = ((r[1] + y) * atlas.image.width + r[0] + x) * 4;
          // Fully clear pixels carry no color in either picture.
          if (px[from + 3] == 0 && atlasPx[to + 3] == 0) continue;
          for (var k = 0; k < 4; k++) {
            if ((px[from + k] - atlasPx[to + k]).abs() > 1) {
              differs++;
              break;
            }
          }
        }
      }
      expect(differs, 0, reason: '${i.name} was changed by the packing');
    }
    // No two rectangles overlap.
    final rects = atlas.table.values
        .map((r) => ui.Rect.fromLTWH(r[0] + 0.0, r[1] + 0.0, r[2] + 0.0, r[3] + 0.0))
        .toList();
    for (var a = 0; a < rects.length; a++) {
      for (var b = a + 1; b < rects.length; b++) {
        expect(rects[a].overlaps(rects[b]), isFalse, reason: 'rects $a and $b overlap');
      }
    }
  });

  test('writes the atlas, its table and a contact sheet when the folder variable is set', () async {
    final directory = Directory(_folder!)..createSync(recursive: true);
    final atlas = await packAtlas(icons);
    File('${directory.path}/icons.png').writeAsBytesSync(await pngBytes(atlas.image));
    File('${directory.path}/icons.json').writeAsStringSync(atlas.tableJson());
    File('${directory.path}/contact.png').writeAsBytesSync(await pngBytes(await contactSheet(icons)));
    expect(File('${directory.path}/icons.png').lengthSync(), greaterThan(1000));
  }, skip: _folder == null ? 'set $_folderVariable to a folder to write the atlas' : false);

  group('the star, bolt and check copies match the 2D status icons at 256 px (at most 2% of pixels differ by more than 24 levels)', () {
    // The copy's 256 px cell holds its 240 px picture 8 px in from each edge. The 2D icon is 60 logical px inside 2 px
    // of padding in a 64 logical px boundary, rendered at pixelRatio 4, so both pictures are 256 px with the icon in
    // the same place and no resampling.
    Future<void> expectSame(WidgetTester tester, String name, CityStatusIconKind kind) async {
      final copy = icons.firstWhere((i) => i.name == name).image;
      final key = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: CityStatusIcon(kind: kind, size: 60),
              ),
            ),
          ),
        ),
      );
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
      await tester.runAsync(() async {
        final twoD = await boundary.toImage(pixelRatio: 4);
        expect(twoD.width, 256);
        expect(twoD.height, 256);
        final twoDPixels = await straightRgba(twoD);
        final copyPixels = await straightRgba(copy);
        final differing = _differingPixels(twoDPixels, copyPixels);
        expect(
          differing / _pixels256,
          lessThanOrEqualTo(0.02),
          reason: '$name: $differing of $_pixels256 px differ by more than 24 levels',
        );
      });
    }

    testWidgets('star', (tester) => expectSame(tester, 'star', CityStatusIconKind.star));
    testWidgets('bolt', (tester) => expectSame(tester, 'bolt', CityStatusIconKind.bolt));
    testWidgets('check', (tester) => expectSame(tester, 'check', CityStatusIconKind.check));
  });
}
