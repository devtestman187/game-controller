import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../night/city_broadcaster.dart';
import '../night/city_night_provider.dart';
import '../night/city_stop_provider.dart';
import '../night/night_flow.dart';
import '../night/night_flow_provider.dart';
import '../night/night_settings.dart';
import '../night/night_vote.dart';
import '../night/party_night.dart';
import '../night/vote_round.dart';
import '../providers.dart';
import '../text/night_text.dart';
import '../ui/map_home_way_on.dart' show mapHomeWaysOn;
import '../ui/night_between_games.dart' show nightPicksNextFor;
import 'feed_codec.dart';
import 'godot_map_home.dart';

/// How often the wait bar moves while the next game's how-to card waits.
const _defaultWaitTick = Duration(milliseconds: 500);

/// The code a tap on the host screen runs, handed in by the screen that owns it (a widget's State holds the context
/// that opening a game needs). The driver calls these only for an `input` it has checked against the rules the screen's
/// own button follows; the rules of the night stay where they are.
final class GodotTaps {
  /// [start] is the map home's Start game button (what `startPicked` runs in night_between_games.dart). [vote] is the
  /// hosting device's own vote tap on a card id (what its choices screen runs for a tapped card). [playsHere] says
  /// whether this device plays here (a hosting phone that only shows the game does not vote).
  const GodotTaps({required this.start, required this.vote, this.playsHere = _always});

  /// Presses the map home's Start game button.
  final void Function() start;

  /// Taps the vote card with this id for the device's own player.
  final void Function(String cardId) vote;

  /// Whether this device plays here.
  final bool Function() playsHere;

  static bool _always() => true;
}

/// Follows the night from the flow and the state, with no widget, and tells [home] when a map home starts, changes and
/// ends. The listeners close with [ref]. Nothing here changes the night: the flow's timers, the vote and the stop stay
/// in Dart as they are.
///
/// The map home shows (a City Rush night only) at each scoreboard until its stop starts, then again at the next game's
/// how-to card once that stop has ended. The stop itself is Flutter's. [home.endNight] runs when the night ends or is
/// abandoned.
///
/// An `input` from Godot (docs/godot-feed.md) reaches [taps], only when the same tap on the host screen would work;
/// with no [taps] every input is ignored.
void attachGodotHome(
  Ref ref,
  GodotMapHome home, {
  Duration waitTick = _defaultWaitTick,
  String look = 'night',
  GodotTaps? taps,
}) {
  final driver = _Driver(ref, home, waitTick, look, taps);
  ref.onDispose(driver.dispose);
  void listen<T>(ProviderListenable<T> provider) => ref.listen<T>(provider, (_, _) => driver.sync());
  listen(partyNightProvider);
  listen(cityNightProvider);
  listen(nightVoteProvider);
  listen(cityStopProvider);
  listen(nightFlowControllerProvider);
  listen(nightFlowEventProvider);
  driver.sync();
}

final class _Driver {
  _Driver(this._ref, this._home, this._waitTick, this._look, this._taps) {
    if (_taps != null) _inputs = _home.reports.listen(_onReport);
  }

  final Ref _ref;
  final GodotMapHome _home;
  final Duration _waitTick;
  final String _look;
  final GodotTaps? _taps;
  StreamSubscription<GodotMessage>? _inputs;

  bool _started = false;
  bool _shown = false;
  bool _stopRan = false;
  bool _disposed = false;
  NightStage? _lastStage;
  String? _lastSent;
  Timer? _waitTimer;
  int _waitLeftMs = 0;

  void dispose() {
    _disposed = true;
    _waitTimer?.cancel();
    _waitTimer = null;
    unawaited(_inputs?.cancel());
    _inputs = null;
  }

  void _onReport(GodotMessage message) {
    if (_disposed || message is! GodotInput) return;
    final taps = _taps;
    if (taps == null) return;
    try {
      switch (message.what) {
        case 'start' || 'next':
          if (_startWorks()) taps.start();
        case 'vote':
          final id = _voteCardAt(message.index, taps);
          if (id != null) taps.vote(id);
      }
    } on Object catch (error) {
      developer.log('an input could not be run: $error', name: 'godot_feed');
    }
  }

  /// Whether the Start game button works now: the map home is up at the how-to card of a night that picks its next game,
  /// not over, with no stop running. These are the checks the screen's button follows (night_map_home_screen.dart).
  bool _startWorks() {
    if (!_shown || _ref.read(cityStopProvider) != null) return false;
    final night = _ref.read(partyNightProvider);
    if (night == null || night.isOver) return false;
    if (!nightPicksNextFor(_ref.read(nightSettingsProvider).picker)) return false;
    return mapHomeWaysOn(_ref.read(nightFlowControllerProvider), isOnTop: false);
  }

  /// The id of vote card [index] when the hosting device's own player may tap it now, else null: the vote is open and
  /// shown (the scoreboard's, not the how-to card's), the device plays here, and [index] is in the offered list.
  String? _voteCardAt(int? index, GodotTaps taps) {
    if (index == null || !_shown || !taps.playsHere()) return null;
    if (_ref.read(nightFlowControllerProvider)?.flow.stage != NightStage.scoreboard) return null;
    final vote = _ref.read(nightVoteProvider);
    if (vote == null || !vote.isOpen || index < 0 || index >= vote.offered.length) return null;
    return vote.offered[index].id;
  }

  void sync() {
    if (_disposed) return;
    final night = _ref.read(partyNightProvider);
    final city = _ref.read(cityNightProvider);
    final flow = _ref.read(nightFlowControllerProvider);
    if (night == null || night.isEndedEarly || city == null || flow == null) {
      _end();
      return;
    }
    final stopActive = _ref.read(cityStopProvider) != null;
    final stage = flow.flow.stage;
    // A new scoreboard or a started round begins a new gap between games; a stop that starts in it is then over for good.
    if (stage == NightStage.round || (stage == NightStage.scoreboard && _lastStage != NightStage.scoreboard)) {
      _stopRan = false;
    }
    if (stopActive) _stopRan = true;
    _lastStage = stage;

    final shows =
        !stopActive && ((stage == NightStage.scoreboard && !_stopRan) || (stage == NightStage.howTo && _stopRan));
    if (!shows) {
      _leave();
      return;
    }
    final cityMessage = cityStateOf(city);
    if (cityMessage == null) {
      _leave();
      return;
    }
    final inHowTo = stage == NightStage.howTo;
    final vote = inHowTo ? null : _ref.read(nightVoteProvider);
    final feedVote = vote == null || !vote.isOpen
        ? null
        : FeedVote(
            options: [for (final v in vote.offered) v.id],
            counts: [for (final v in vote.offered) vote.counts[v.id] ?? 0],
            leftMs: vote.secondsLeft * 1000,
          );
    final FeedWait? wait;
    if (inHowTo) {
      final total = flow.pacing.howTo.inMilliseconds;
      if (!_shown) _waitLeftMs = total;
      wait = FeedWait(totalMs: total, leftMs: _waitLeftMs);
    } else if (feedVote != null) {
      wait = FeedWait(totalMs: voteDuration.inMilliseconds, leftMs: feedVote.leftMs);
    } else {
      wait = null;
    }
    final cityPayload = cityMessage.toPayload();
    const title = NightText.partyNight;
    final key = jsonEncode([cityPayload, feedVote?.toJson(), wait?.toJson(), title]);
    if (!_shown) {
      _shown = true;
      _started = true;
      _lastSent = key;
      unawaited(
        _home
            .enterHome(init: _initOf(city.playerIds), city: cityPayload, vote: feedVote, wait: wait, title: title)
            .catchError((Object _) {}),
      );
    } else if (key != _lastSent) {
      _lastSent = key;
      _home.update(city: cityPayload, vote: feedVote, wait: wait, title: title);
    }
    if (inHowTo) {
      _waitTimer ??= Timer.periodic(_waitTick, (_) => _tickWait());
    } else {
      _stopWaitTimer();
    }
  }

  void _tickWait() {
    if (_disposed || !_shown) return;
    _waitLeftMs = (_waitLeftMs - _waitTick.inMilliseconds).clamp(0, 1 << 30);
    sync();
  }

  void _stopWaitTimer() {
    _waitTimer?.cancel();
    _waitTimer = null;
  }

  void _leave() {
    _stopWaitTimer();
    if (!_shown) return;
    _shown = false;
    _lastSent = null;
    _home.leaveHome();
  }

  void _end() {
    _stopWaitTimer();
    _shown = false;
    _stopRan = false;
    _lastStage = null;
    _lastSent = null;
    if (!_started) return;
    _started = false;
    unawaited(_home.endNight());
  }

  FeedInit _initOf(List<String> nightIds) {
    final roster = _ref.read(gamePlayersProvider);
    final players = <FeedPlayer>[];
    for (var seat = 0; seat < nightIds.length; seat++) {
      for (final p in roster) {
        if (p.id == nightIds[seat]) {
          players.add(
            FeedPlayer(id: p.id, name: NightText.playerName(p.nickname, p.number), color: p.color, seat: seat),
          );
        }
      }
    }
    return FeedInit(look: _look, lightsPer: 2, headlights: false, players: players);
  }
}
