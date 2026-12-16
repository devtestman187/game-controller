import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

RallyToast _toast(String text, RallyToastKind kind) =>
    RallyToast(text: text, color: const Color(0xFF8A8A8A), ttl: 2.5, kind: kind);

RallyToast _boost(String text) => _toast(text, RallyToastKind.boost);
RallyToast _last() => _toast('Last call!', RallyToastKind.lastCall);
RallyToast _finish(String text) => _toast(text, RallyToastKind.finish);

List<String> _shown(RallyToastQueue q) => [for (final t in q.visible) t.text];

void main() {
  test('rallyToastsBetween tags each toast with its kind', () {
    final car = RallyCarView(
      id: 'p1',
      x: 0,
      y: 0,
      heading: 0,
      speed: 0,
      driftTier: 2,
      boostRemaining: 0.5,
      progress: 0,
      lap: 0,
    );
    final done = RallyCarView(
      id: 'p1',
      x: 0,
      y: 0,
      heading: 0,
      speed: 0,
      driftTier: 0,
      boostRemaining: 1.5,
      progress: 0,
      lap: 0,
      finished: true,
    );
    final prev = RallyView(track: RallyTrack.loopA, time: 1, cars: [car], laps: 3);
    final next = RallyView(track: RallyTrack.loopA, time: 2, cars: [done], laps: 3, lastCallRemaining: 30);
    final kinds = rallyToastsBetween(prev, next, const {'p1': 'Pink'}, const {}).map((t) => t.kind).toList();
    expect(kinds, [RallyToastKind.boost, RallyToastKind.lastCall, RallyToastKind.finish]);
  });

  test('a message on an empty queue shows at once, and only one is shown', () {
    final q = RallyToastQueue()..add([_boost('A boost')]);
    expect(_shown(q), ['A boost']);
    expect(q.visible, hasLength(1));
  });

  test('two boosts show one, then the newest after 1.2 s', () {
    final q = RallyToastQueue()
      ..add([_boost('first')])
      ..add([_boost('second')])
      ..add([_boost('third')]);
    expect(_shown(q), ['first']);
    q.tick(1.0);
    expect(_shown(q), ['first']);
    q.tick(0.3);
    expect(_shown(q), ['third']);
    expect(q.visible, hasLength(1));
  });

  test('a finish during a boost shows at once and drops the waiting ones', () {
    final q = RallyToastQueue()
      ..add([_boost('boost')])
      ..add([_boost('waiting boost')])
      ..add([_last()])
      ..add([_finish('Pink finished!')]);
    expect(_shown(q), ['Pink finished!']);
    q.tick(1.3);
    expect(_shown(q), ['Pink finished!']);
    q.tick(1.5);
    expect(q.visible, isEmpty);
    expect(q.isIdle, isTrue);
  });

  test('a last call waits out a boost for its 1.2 s', () {
    final q = RallyToastQueue()
      ..add([_boost('boost')])
      ..add([_last()]);
    expect(_shown(q), ['boost']);
    q.tick(1.19);
    expect(_shown(q), ['boost']);
    q.tick(0.02);
    expect(_shown(q), ['Last call!']);
  });

  test('a boost never interrupts a shown last call or finish', () {
    final q = RallyToastQueue()
      ..add([_last()])
      ..add([_boost('boost')]);
    q.tick(2.0);
    expect(_shown(q), ['Last call!']);
    q.tick(0.6);
    expect(_shown(q), ['boost']);
    final f = RallyToastQueue()
      ..add([_finish('Pink finished!')])
      ..add([_boost('boost')]);
    f.tick(2.0);
    expect(_shown(f), ['Pink finished!']);
  });

  test('a second finish waits for the first one 1.2 s, and last call beats boost', () {
    final q = RallyToastQueue()
      ..add([_finish('Pink finished!')])
      ..add([_boost('boost'), _last(), _finish('Blue finished!')]);
    expect(_shown(q), ['Pink finished!']);
    q.tick(1.3);
    expect(_shown(q), ['Blue finished!']);
  });

  test('the shown message keeps its 2.5 s life and fades with its ttl', () {
    final q = RallyToastQueue()..add([_boost('boost')]);
    q.tick(2.0);
    expect(q.visible.single.ttl, closeTo(0.5, 1e-9));
    q.tick(0.6);
    expect(q.visible, isEmpty);
  });

  test('a second finish drops a waiting boost', () {
    final q = RallyToastQueue()
      ..add([_finish('Pink finished!')])
      ..add([_boost('waiting boost')])
      ..add([_finish('Blue finished!')]);
    expect(_shown(q), ['Pink finished!']);
    q.tick(1.3);
    expect(_shown(q), ['Blue finished!']);
    q.tick(2.6);
    expect(q.visible, isEmpty);
    expect(q.isIdle, isTrue);
  });

  test('a second finish drops a waiting last call', () {
    final q = RallyToastQueue()
      ..add([_finish('Pink finished!')])
      ..add([_last()])
      ..add([_finish('Blue finished!')]);
    expect(_shown(q), ['Pink finished!']);
    q.tick(1.3);
    expect(_shown(q), ['Blue finished!']);
    q.tick(2.6);
    expect(q.visible, isEmpty);
    expect(q.isIdle, isTrue);
  });
}
