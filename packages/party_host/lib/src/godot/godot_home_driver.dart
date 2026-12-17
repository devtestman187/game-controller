import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../night/city_broadcaster.dart';
import '../night/city_night_provider.dart';
import '../night/city_stop_provider.dart';
import '../night/night_flow.dart';
import '../night/night_flow_provider.dart';
import '../night/night_vote.dart';
import '../night/party_night.dart';
import '../night/vote_round.dart';
import '../providers.dart';
import '../text/night_text.dart';
import 'feed_codec.dart';
import 'godot_map_home.dart';

/// How often the wait bar moves while the next game's how-to card waits.
const _defaultWaitTick = Duration(milliseconds: 500);

/// Follows the night from the flow and the state, with no widget, and tells [home] when a map home starts, changes and
/// ends. The listeners close with [ref]. Nothing here changes the night: the flow's timers, the vote and the stop stay
/// in Dart as they are.
///
/// The map home shows (a City Rush night only) at each scoreboard until its stop starts, then again at the next game's
/// how-to card once that stop has ended. The stop itself is Flutter's. [home.endNight] runs when the night ends or is
/// abandoned.
void attachGodotHome(Ref ref, GodotMapHome home, {Duration waitTick = _defaultWaitTick, String look = 'night'}) {
  final driver = _Driver(ref, home, waitTick, look);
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
  _Driver(this._ref, this._home, this._waitTick, this._look);

  final Ref _ref;
  final GodotMapHome _home;
  final Duration _waitTick;
  final String _look;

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
