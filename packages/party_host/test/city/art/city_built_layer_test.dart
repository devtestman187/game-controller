import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_built_layer.dart';

/// The built layer (map redesign 1c): one baked image, rebaked only when its key changes, never replaced by a stale
/// bake.

String _key({int built = 8, int lit = 24, double w = 1920, double dpr = 1, bool day = false}) => cityBuiltLayerKey(
  built: {for (var i = 0; i < built; i++) 'r0:$i'},
  lit: {for (var i = 0; i < lit; i++) 'l$i'},
  size: ui.Size(w, 1080),
  devicePixelRatio: dpr,
  daylight: day,
);

ui.Image _image() {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(const ui.Rect.fromLTWH(0, 0, 2, 2), ui.Paint());
  return recorder.endRecording().toImageSync(2, 2);
}

void _noop(ui.Canvas canvas) {}

Future<void> _update(CityBuiltLayer layer, String key) =>
    layer.update(key: key, size: const ui.Size(100, 50), devicePixelRatio: 2, record: _noop);

void main() {
  test('rebakes only when the key changes', () async {
    final layer = CityBuiltLayer(raster: (picture, w, h) async => _image());
    await _update(layer, _key());
    expect(layer.bakeCount, 1);
    await _update(layer, _key());
    await _update(layer, _key());
    expect(layer.bakeCount, 1);
    await _update(layer, _key(lit: 23));
    expect(layer.bakeCount, 2);
    await _update(layer, _key(built: 9));
    expect(layer.bakeCount, 3);
    await _update(layer, _key(w: 1280));
    expect(layer.bakeCount, 4);
    await _update(layer, _key(dpr: 2));
    expect(layer.bakeCount, 5);
    await _update(layer, _key(day: true));
    expect(layer.bakeCount, 6);
    layer.dispose();
  });

  test('the key is the same for any set order and differs for different sets', () {
    final a = cityBuiltLayerKey(
      built: {'a', 'b'},
      lit: {'x', 'y'},
      size: const ui.Size(10, 10),
      devicePixelRatio: 1,
      daylight: false,
    );
    final b = cityBuiltLayerKey(
      built: {'b', 'a'},
      lit: {'y', 'x'},
      size: const ui.Size(10, 10),
      devicePixelRatio: 1,
      daylight: false,
    );
    final c = cityBuiltLayerKey(
      built: {'a', 'b'},
      lit: {'x'},
      size: const ui.Size(10, 10),
      devicePixelRatio: 1,
      daylight: false,
    );
    expect(a, b);
    expect(a, isNot(c));
  });

  test('the image is null before the first bake and set after it, at device pixels', () async {
    final sizes = <(int, int)>[];
    final layer = CityBuiltLayer(
      raster: (picture, w, h) async {
        sizes.add((w, h));
        return _image();
      },
    );
    expect(layer.image, isNull);
    expect(layer.bakeCount, 0);
    var changed = 0;
    layer.onChanged = () => changed++;
    await _update(layer, _key());
    expect(layer.image, isNotNull);
    expect(sizes, [(200, 100)]);
    expect(changed, 1);
    expect(layer.lastBakeMs, greaterThanOrEqualTo(0));
    layer.dispose();
    expect(layer.image, isNull);
  });

  test('a stale bake that ends after a newer one is dropped and disposed', () async {
    final pending = <Completer<ui.Image>>[];
    final layer = CityBuiltLayer(
      raster: (picture, w, h) {
        final c = Completer<ui.Image>();
        pending.add(c);
        return c.future;
      },
    );
    final first = _update(layer, _key());
    final second = _update(layer, _key(lit: 23));
    expect(pending.length, 2);
    final newer = _image();
    final older = _image();
    pending[1].complete(newer);
    await second;
    expect(layer.image, same(newer));
    pending[0].complete(older);
    await first;
    expect(layer.image, same(newer));
    expect(older.debugDisposed, isTrue);
    expect(newer.debugDisposed, isFalse);
    layer.dispose();
  });

  test('a replaced image is disposed', () async {
    final made = <ui.Image>[];
    final layer = CityBuiltLayer(
      raster: (picture, w, h) async {
        final image = _image();
        made.add(image);
        return image;
      },
    );
    await _update(layer, _key());
    await _update(layer, _key(lit: 23));
    expect(made[0].debugDisposed, isTrue);
    expect(layer.image, same(made[1]));
    layer.dispose();
    expect(made[1].debugDisposed, isTrue);
  });

  test('a bake that throws is retried with the same key', () async {
    var calls = 0;
    final made = <ui.Image>[];
    final layer = CityBuiltLayer(
      raster: (picture, w, h) async {
        calls++;
        if (calls == 1) throw StateError('raster failed');
        final image = _image();
        made.add(image);
        return image;
      },
    );
    await expectLater(_update(layer, _key()), throwsStateError);
    expect(layer.image, isNull);
    await _update(layer, _key());
    expect(calls, 2);
    expect(layer.bakeCount, 2);
    expect(layer.image, same(made[0]));
    layer.dispose();
  });

  test('a record callback that throws once does not stick: the same key bakes again', () async {
    var records = 0;
    var calls = 0;
    final made = <ui.Image>[];
    final layer = CityBuiltLayer(
      raster: (picture, w, h) async {
        calls++;
        final image = _image();
        made.add(image);
        return image;
      },
    );
    void recordOnce(ui.Canvas canvas) {
      records++;
      if (records == 1) throw StateError('record failed');
    }

    await expectLater(
      layer.update(key: _key(), size: const ui.Size(100, 50), devicePixelRatio: 2, record: recordOnce),
      throwsStateError,
    );
    expect(layer.image, isNull);
    expect(calls, 0);
    await layer.update(key: _key(), size: const ui.Size(100, 50), devicePixelRatio: 2, record: recordOnce);
    expect(records, 2);
    expect(calls, 1);
    expect(layer.bakeCount, 2);
    expect(layer.image, same(made[0]));
    layer.dispose();
  });

  test('a bake from an older generation that throws does not clear the newer key', () async {
    final pending = <Completer<ui.Image>>[];
    final layer = CityBuiltLayer(
      raster: (picture, w, h) {
        final c = Completer<ui.Image>();
        pending.add(c);
        return c.future;
      },
    );
    final first = _update(layer, _key());
    final second = _update(layer, _key(lit: 23));
    expect(pending.length, 2);
    pending[0].completeError(StateError('old bake failed'));
    await expectLater(first, throwsStateError);
    final newer = _image();
    pending[1].complete(newer);
    await second;
    expect(layer.image, same(newer));
    await _update(layer, _key(lit: 23));
    expect(layer.bakeCount, 2);
    expect(pending.length, 2);
    layer.dispose();
  });
}
