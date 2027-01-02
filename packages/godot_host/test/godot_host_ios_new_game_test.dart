// Opening the new game on an iPhone: what its Dart, Swift and GDScript sides must agree on, and the cover's picture.
// Nothing here compiles Swift (there is no Xcode here), so only names, colors, places and a few orders are checked.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

/// PAPER in newgame/scripts/style.gd: fff6e4.
const _paper = [0xFF, 0xF6, 0xE4];

/// Of the loading page's safe height: a face's side, the step from one to the next (a quarter of a side between two)
/// and their top (newgame/scripts/loading_screen.gd).
const _side = 0.18;
const _step = 0.225;
const _top = 0.28;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String read(String path) => File(path).existsSync() ? File(path).readAsStringSync() : '';
  String code(String path) => read(path).replaceAll(RegExp(r'//.*'), '');

  final dart = code('lib/new_game.dart');
  final swift = code('ios/Sources/GodotHost/GodotHostController.swift');
  final cover = code('ios/Sources/GodotHost/GodotCoverView.swift');
  final scene = code('../../controller_app/ios/Runner/SceneDelegate.swift');

  for (final name in ['opensOld', 'faces', 'open', 'drawn', 'front', 'back', 'uncover', 'record']) {
    test('"$name" is the same word in Dart and Swift', () {
      expect(dart, contains("'$name'"));
      expect(swift, contains('public static let $name = "$name"'));
    });
  }

  test('the new game is told that it runs inside an app, with a flag it knows', () {
    expect(swift, contains('["--embedded"]'));
    expect(read('../../newgame/scripts/flags.gd'), contains('"--embedded"'));
  });

  test('the first pictures are counted only after the engine is set up', () {
    final arm = swift.substring(swift.indexOf('private func arm()'), swift.indexOf('private func observeScenes()'));
    final setUp = arm.indexOf('self.armed = true');
    expect(setUp, greaterThan(0));
    expect(arm.indexOf('self.pictures.engineIsSetUp()'), greaterThan(setUp));
    expect('engineIsSetUp()'.allMatches(swift), hasLength(1));
  });

  test('the icon offers the old game on iPhone and iPad, and the app knows before its first page asks', () {
    expect(scene, contains('localizedTitle: "Old game"'));
    expect(scene, isNot(contains('userInterfaceIdiom')));
    final asked = scene.indexOf('GodotHostController.shared.oldGameAsked = true');
    expect(asked, greaterThan(0));
    expect(scene.indexOf('super.scene('), greaterThan(asked));
    // Only the icon's "Old game" keeps the new game shut: the kind of device does not.
    expect(swift, contains('.ok(oldGameAsked ? "yes" : "no")'));
  });

  test('the new game asks for a window at least 800 x 500 points, the old map does not', () {
    expect(swift, contains('if newGame { GodotWindowSize.keepWide() }'));
    final size = code('ios/Sources/GodotHost/GodotWindowSize.swift');
    expect(size, contains('sizeRestrictions?.minimumSize = CGSize(width: 800, height: 500)'));
  });

  test("in an upright window the cover's picture keeps to the loading page's landscape band", () {
    // safe_area.gd: upright, the page is 5 high for 8 wide, in the middle; 5 / 8 = 0.625.
    expect(cover, contains('root.bounds.height > root.bounds.width'));
    expect(cover, contains('picture.heightAnchor.constraint(equalTo: safe.widthAnchor, multiplier: 0.625)'));
    expect(cover, contains('picture.centerYAnchor.constraint(equalTo: safe.centerYAnchor)'));
  });

  test("the cover has the game's paper, and its picture from the app's own assets", () {
    expect(cover, contains('UIColor(red: 255 / 255, green: 246 / 255, blue: 228 / 255, alpha: 1)'));
    expect(cover, contains('UIImage(named: "LoadingFaces")'));
  });

  group("the cover's picture", () {
    const folder = '../../controller_app/ios/Runner/Assets.xcassets/LoadingFaces.imageset';
    late int px;
    late ByteData dots;

    List<int> at(double x, double y) {
      final from = ((y * px).floor() * px + (x * px).floor()) * 4;
      return [for (var i = 0; i < 3; i++) dots.getUint8(from + i)];
    }

    setUpAll(() async {
      expect(read('$folder/Contents.json'), contains('"LoadingFaces.png"'));
      final codec = await ui.instantiateImageCodec(File('$folder/LoadingFaces.png').readAsBytesSync());
      final image = (await codec.getNextFrame()).image;
      expect(image.width, image.height, reason: 'a square, laid over the safe height');
      px = image.width;
      dots = (await image.toByteData())!;
    });

    test('is sharp enough: the largest iPhone has (440 - 21) x 3 px of safe height', () {
      expect(px, greaterThanOrEqualTo(1257));
    });

    test('has a face in each of the four places and only paper between and around them', () {
      const wide = _step * 3 + _side;
      for (var seat = 0; seat < 4; seat++) {
        final left = (1 - wide) / 2 + _step * seat;
        // The middle of a face lies on its nose or cheeks.
        expect(at(left + _side / 2, _top + _side / 2), isNot(_paper), reason: 'face $seat');
        // The middle of the gap after it (after the last one: the same place outside).
        expect(at(left + _side + (_step - _side) / 2, _top + _side / 2), _paper, reason: 'beside face $seat');
      }
      for (final (x, y) in [(0.0, 0.0), (0.999, 0.999), (0.5, 0.2), (0.5, 0.6), (0.5, 0.9)]) {
        expect(at(x, y), _paper, reason: '$x, $y');
      }
    });
  });
}
