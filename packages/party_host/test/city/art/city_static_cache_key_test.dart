import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';

/// Map redesign 3f-g: the static image is kept per size and pixel ratio, but it also holds the look's colours
/// and the daylight ground. A painter with another look or daylight flag must not copy a stale image.

const _size = Size(960, 540);

/// A canvas that counts every call it is asked for, by method name.
class _CountingCanvas implements Canvas {
  final calls = <String, int>{};

  @override
  Float64List getTransform() => Matrix4.identity().storage;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName.toString();
    calls[name] = (calls[name] ?? 0) + 1;
    return null;
  }

  int get total => calls.values.fold(0, (sum, count) => sum + count);
}

ToyLook _menu() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

ToyLook _tv() => ToyLook.build(palette: ToyPalette.sunny, tv: true);

CityPainter _painter(CityStaticCache cache, {ToyLook? look, bool daylight = false, Board? board}) {
  final theBoard = board ?? boardFor(4);
  return CityPainter(
    layout: CityLayout.compute(size: _size, board: theBoard, rules: CityRules.standard),
    board: theBoard,
    look: look ?? _menu(),
    cache: cache,
    daylight: daylight,
  );
}

/// Paints [painter] once on a counting canvas and returns the calls it made.
_CountingCanvas _paint(CityPainter painter) {
  final canvas = _CountingCanvas();
  painter.paint(canvas, _size);
  return canvas;
}

/// Runs [trigger] and waits for the build it starts to finish.
Future<void> _untilNextBuild(WidgetTester tester, CityStaticCache cache, void Function() trigger) async {
  final done = Completer<void>();
  void onBuilt() {
    if (!done.isCompleted) done.complete();
  }

  cache.addListener(onBuilt);
  try {
    trigger();
    await tester.runAsync(
      () => done.future.timeout(untilBuiltTimeout, onTimeout: () => throw TestFailure('no build within timeout')),
    );
  } finally {
    cache.removeListener(onBuilt);
  }
}

/// Builds the first image with [first], then paints [second] on the same cache and returns its first frame.
Future<_CountingCanvas> _paintSecond(WidgetTester tester, CityPainter first, CityPainter second) async {
  final cache = first.cache;
  addTearDown(cache.dispose);
  await _untilNextBuild(tester, cache, () => _paint(first));
  expect(cache.buildCount, 1);
  expect(_paint(first).calls.keys.toList(), ['Symbol("drawImageRect")'], reason: 'the first painter copies its image');
  return _paint(second);
}

void main() {
  test('the two looks used here differ', () {
    expect(_menu(), isNot(_tv()));
  });

  testWidgets('another look at the same size does not copy the old look\'s image', (tester) async {
    final cache = CityStaticCache();
    final frame = await _paintSecond(tester, _painter(cache), _painter(cache, look: _tv()));
    expect(frame.total, greaterThan(1), reason: 'the stale image was copied instead of drawing the new look');
  });

  testWidgets('a changed daylight flag at the same size does not copy the old ground', (tester) async {
    final cache = CityStaticCache();
    final frame = await _paintSecond(tester, _painter(cache), _painter(cache, daylight: true));
    expect(frame.total, greaterThan(1), reason: 'the night image was copied for a daylight painter');
  });

  testWidgets('the new look gets its own image once, and later frames only copy it', (tester) async {
    final cache = CityStaticCache();
    final second = _painter(cache, look: _tv());
    await _paintSecond(tester, _painter(cache), second);
    await _untilNextBuild(tester, cache, () => _paint(second));
    expect(cache.buildCount, 2);
    for (var i = 0; i < 5; i++) {
      expect(_paint(second).calls.keys.toList(), ['Symbol("drawImageRect")']);
    }
    expect(cache.buildCount, 2, reason: 'no rebuild per frame');
  });

  testWidgets('another board with the same look and flag keeps the image and builds nothing', (tester) async {
    final cache = CityStaticCache();
    final frame = await _paintSecond(tester, _painter(cache), _painter(cache, board: boardFor(3)));
    expect(frame.calls.keys.toList(), [
      'Symbol("drawImageRect")',
    ], reason: 'the static layer draws nothing of the board');
    expect(cache.buildCount, 1);
  });
}
