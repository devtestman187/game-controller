import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'support/look.dart';

/// A big crate and a small ball on one board: the same fixture the worker
/// moment tests use, so each face comes from the moment that shows it.
Puzzle fixture() => Puzzle.parse('''
{"id": "work", "name": "Work", "level": "easy", "pieces": [
  {"id": "crate", "shape": {"rect": [10, 10]}, "color": "#AA7744", "at": [100, 40], "big": true},
  {"id": "ball", "shape": {"circle": 5}, "color": "#00FF00", "at": [30, 20]}
]}''');

PieceView crate(
  double x,
  double y, {
  PieceState state = PieceState.held,
  List<int> holders = const [1],
  bool calling = false,
  double angle = 0,
}) => PieceView(x: x, y: y, angle: angle, state: state, holders: holders, calling: calling);

PieceView ball(double x, double y) => PieceView(x: x, y: y, angle: 0, state: PieceState.tray);

PlayerView player(double x, double y, {int? held}) => PlayerView(number: 1, x: x, y: y, held: held);

PuzzleSnapshot board(
  List<PieceView> pieces,
  List<PlayerView> players, {
  PuzzlePhase phase = PuzzlePhase.playing,
  int timeLeftMs = 60000,
}) => PuzzleSnapshot(puzzleId: 'work', timeLeftMs: timeLeftMs, phase: phase, pieces: pieces, players: players);

MatchSnapshot only(PuzzleSnapshot b) => MatchSnapshot(boards: [b]);

WorkerMoments watching(PuzzleSnapshot first) => WorkerMoments(fixture())..observe(only(first), 1000);

/// One scene per face: the moments, the game time it is drawn at, and the
/// snapshot the board is drawn from.
typedef Scene = ({WorkerMoments moments, int nowMs, PuzzleSnapshot snapshot, WorkerFace face});

final standing = board([crate(60, 45), ball(10, 10)], [player(40, 45)]);
final holding = board([crate(60, 45), ball(10, 10)], [player(55, 45, held: 0)]);

Scene smileScene() => (moments: watching(standing), nowMs: 1000, snapshot: standing, face: WorkerFace.smile);

Scene blinkScene() => (moments: watching(standing), nowMs: 2800, snapshot: standing, face: WorkerFace.blink);

Scene happyScene() {
  final m = watching(board([crate(60, 45), ball(10, 10)], [player(60, 45, held: 0)]));
  final dropped = board([crate(60, 45, state: PieceState.locked, holders: const []), ball(10, 10)], [player(60, 45)]);
  m.observe(only(dropped), 1200);
  return (moments: m, nowMs: 1200, snapshot: dropped, face: WorkerFace.happy);
}

Scene oopsScene() {
  final m = watching(board([crate(60, 45), ball(10, 10)], [player(60, 45, held: 0)]));
  final dropped = board([crate(60, 45, state: PieceState.wrong, holders: const []), ball(10, 10)], [player(60, 45)]);
  m.observe(only(dropped), 1200);
  return (moments: m, nowMs: 1200, snapshot: dropped, face: WorkerFace.oops);
}

Scene callScene() {
  final calling = board([crate(60, 45, calling: true), ball(10, 10)], [player(55, 45, held: 0)]);
  return (moments: watching(calling), nowMs: 3000, snapshot: calling, face: WorkerFace.call);
}

Scene effortScene() {
  final m = watching(holding);
  final turned = board([crate(60, 45, angle: 30), ball(10, 10)], [player(55, 45, held: 0)], timeLeftMs: 60000 - 100);
  m.observe(only(turned), 1200);
  return (moments: m, nowMs: 1200, snapshot: turned, face: WorkerFace.effort);
}

/// The board drawn with [scene]'s worker, as raw RGBA bytes of a 400 by 300
/// image.
Future<Uint8List> paintScene(WidgetTester tester, Scene scene) async {
  const w = 400;
  const h = 300;
  final image = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, 400, 300));
    PuzzlePainter(
      fixture(),
      scene.snapshot,
      look: sunny,
      workers: scene.moments,
      nowMs: scene.nowMs,
      hud: false,
    ).paint(canvas, const Size(400, 300));
    return recorder.endRecording().toImage(w, h);
  });
  final data = (await tester.runAsync(() => image!.toByteData()))!;
  return data.buffer.asUint8List();
}

/// Position-weighted hash of every byte: each byte is weighted by its 1-based
/// index, so moving a pixel changes the hash even when the colors are the same.
int pixelHash(Uint8List rgba) {
  var h = 0;
  for (var i = 0; i < rgba.length; i++) {
    h = (h * 31 + (i + 1) * rgba[i]) & 0x7fffffff;
  }
  return h;
}

void main() {
  testWidgets('each worker face draws its own non-empty picture', (tester) async {
    final scenes = {
      'smile': smileScene(),
      'blink': blinkScene(),
      'happy': happyScene(),
      'oops': oopsScene(),
      'call': callScene(),
      'effort': effortScene(),
    };
    final pictures = <String, Uint8List>{};
    for (final entry in scenes.entries) {
      final scene = entry.value;
      expect(scene.moments.poseOf(0, 1, scene.nowMs).face, scene.face, reason: entry.key);
      final bytes = await paintScene(tester, scene);
      // Non-empty: some pixel differs from the corner's, so the face is drawn on the board.
      final corner = bytes.sublist(0, 4);
      var differs = 0;
      for (var i = 0; i < bytes.length; i += 4) {
        if (bytes[i] != corner[0] || bytes[i + 1] != corner[1] || bytes[i + 2] != corner[2]) differs++;
      }
      expect(differs, greaterThan(0), reason: '${entry.key} draws something');
      pictures[entry.key] = bytes;
    }
    final names = pictures.keys.toList();
    for (var i = 0; i < names.length; i++) {
      for (var j = i + 1; j < names.length; j++) {
        expect(pictures[names[i]], isNot(equals(pictures[names[j]])), reason: '${names[i]} and ${names[j]} differ');
      }
    }
  });

  testWidgets('each worker face matches its pinned picture', (tester) async {
    final scenes = {
      'smile': smileScene(),
      'blink': blinkScene(),
      'happy': happyScene(),
      'oops': oopsScene(),
      'call': callScene(),
      'effort': effortScene(),
    };
    const pinned = {
      'smile': 192007587,
      'blink': 445345720,
      'happy': 1303809578,
      'oops': 1752202610,
      'call': 1013944975,
      'effort': 578417733,
    };
    final actual = <String, int>{};
    for (final entry in scenes.entries) {
      actual[entry.key] = pixelHash(await paintScene(tester, entry.value));
    }
    expect(actual, pinned);
  });
}
