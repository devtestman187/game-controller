/// How a map view follows one sprite family: one member at a time, and across a change of member (dusk) the old sprites
/// stay drawn until the new ones have landed.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'city_house_sprites_provider.dart' show CitySpriteKey;

/// The sprites of one family that a map view draws, and the subscriptions that keep them loaded.
///
/// [follow] moves to a member. While that member loads, the previous member stays subscribed (so it is not freed) and its
/// sprites stay in [valueFor]; when the new ones land the old subscription is let go, and the old sprites are freed after
/// the next frame by the provider. A reload (the New look switch going off) or a null member empties [valueFor] at once.
/// A failed load keeps what is drawn. Nothing here ever answers null just because a swap is under way, so the map never
/// falls back to the painter's houses for a frame.
final class CitySpriteFollow<T extends Object> {
  /// [onChange] runs when the sprites to draw change outside a build (the new ones landed, or were let go).
  /// [standIn] makes a view of held sprites that answers with the held set whichever time of day is asked for; without it
  /// the held sprites are returned as they are.
  CitySpriteFollow({required this.onChange, this.standIn});

  final void Function() onChange;
  final T Function(T held, bool daylight)? standIn;

  ProviderContainer? _container;
  CitySpriteKey? _key;
  ProviderSubscription<AsyncValue<T?>>? _current;
  ProviderSubscription<AsyncValue<T?>>? _previous;
  T? _value;
  bool? _valueDaylight;
  T? _view;
  bool? _viewDaylight;

  /// The sprites to draw when the map is at [daylight]: the loaded ones, or a stand-in view of the held set while the
  /// member for [daylight] loads; null when there are none (the painter draws).
  T? valueFor(bool daylight) {
    final value = _value;
    final held = _valueDaylight;
    final make = standIn;
    if (value == null || held == null || held == daylight || make == null) return value;
    if (_view == null || _viewDaylight != held) {
      _view = make(value, held);
      _viewDaylight = held;
    }
    return _view;
  }

  /// Moves to [provider] (the member for [key]) in [container]; nothing happens when that is where it already is. The
  /// value found now is taken without [onChange]: this may run inside a build.
  void follow(ProviderContainer container, CitySpriteKey key, FutureProvider<T?> provider) {
    if (identical(container, _container) && key == _key) return;
    final sameContainer = identical(container, _container);
    final previous = _current;
    if (!sameContainer) {
      close();
      _value = null;
      _valueDaylight = null;
      _view = null;
    } else {
      // The old member stays subscribed (alive) until the new one has landed.
      _previous?.close();
      _previous = previous;
    }
    _container = container;
    _key = key;
    final subscription = _current = container.listen<AsyncValue<T?>>(provider, (_, next) => _onNext(next, key));
    final loaded = _loaded(subscription.read());
    if (loaded != null) _adopt(loaded, key);
  }

  T? _loaded(AsyncValue<T?> value) => value.hasValue && !value.isLoading ? value.value : null;

  void _adopt(T sprites, CitySpriteKey key) {
    _value = sprites;
    _valueDaylight = key.daylight;
    _view = null;
    _previous?.close();
    _previous = null;
  }

  void _onNext(AsyncValue<T?> next, CitySpriteKey key) {
    if (key != _key) return;
    final loaded = _loaded(next);
    if (loaded != null) {
      if (identical(loaded, _value)) return;
      _adopt(loaded, key);
      onChange();
      return;
    }
    // A first load under way, or a failed one: what is drawn stays.
    if (next.isLoading && !next.hasValue) return;
    if (next.hasError && !next.hasValue) return;
    // The switch went off (the member reloads, then holds null): nothing is drawn.
    if (_value == null) return;
    _value = null;
    _valueDaylight = null;
    _view = null;
    _previous?.close();
    _previous = null;
    onChange();
  }

  /// Lets go of every subscription.
  void close() {
    _current?.close();
    _current = null;
    _previous?.close();
    _previous = null;
  }
}
