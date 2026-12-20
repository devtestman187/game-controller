import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:ui' show PlatformDispatcher;

import 'package:connection/connection.dart' show GamePlayer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../city/art/city_gate.dart' show cityGateWords;
import '../city/art/city_marks.dart' show cityDistrictNames;
import '../city/art/city_standing.dart';
import '../city/city_night.dart';
import '../city/city_snapshot.dart';
import '../look_providers.dart' show lookClockProvider, lookSettingsProvider;
import '../night/city_broadcaster.dart';
import '../night/city_night_provider.dart';
import '../night/city_stop_provider.dart';
import '../night/night_final.dart';
import '../night/night_flow.dart';
import '../night/night_flow_provider.dart';
import '../night/night_pick_provider.dart';
import '../night/night_settings.dart';
import '../night/night_state.dart';
import '../night/night_vote.dart';
import '../night/party_night.dart';
import '../night/vote_round.dart';
import '../providers.dart';
import '../text/map_home_text.dart';
import '../text/night_text.dart';
import '../text/variant_text.dart';
import '../ui/host_seat.dart' show isOnHostScreen;
import '../ui/map_home_way_on.dart' show mapHomeWaysOn;
import '../ui/map_home_words.dart';
import '../ui/map_shop/map_shop_text.dart' show MapShopText;
import '../ui/night_between_games.dart' show nightPicksNextFor;
import 'feed_codec.dart';
import 'godot_map_home.dart';

/// How often the wait bar moves while the next game's how-to card waits.
const _defaultWaitTick = Duration(milliseconds: 500);

/// Whether the system asks for reduced motion, read at each sync (a change shows in the next init or home).
final systemCalmProvider = Provider<bool Function()>(
  (ref) =>
      () => PlatformDispatcher.instance.accessibilityFeatures.disableAnimations,
);

/// The code a tap on the host screen runs, handed in by the screen that owns it (a widget's State holds the context
/// that opening a game needs). The driver calls these only for an `input` it has checked against the rules the screen's
/// own button follows; the rules of the night stay where they are.
final class GodotTaps {
  /// [start] is the map home's Start game button (what `startPicked` runs in night_between_games.dart). [vote] is the
  /// hosting device's own vote tap on a card id (what its choices screen runs for a tapped card). [playsHere] says
  /// whether this device plays here (a hosting phone that only shows the game does not vote). [canVote] is the device's
  /// own check that a vote would land now (a round is on, not ended, not locked), which party_host cannot see; the
  /// driver's `voteHere` and its vote rule both need it. [myPick] is the index, in the vote's offered list, of the device's own player's pick (the
  /// same i as a vote input), or null when none or unknown.
  const GodotTaps({
    required this.start,
    required this.vote,
    this.playsHere = _always,
    this.canVote = _always,
    this.myPick = _noPick,
  });

  /// Presses the map home's Start game button.
  final void Function() start;

  /// Taps the vote card with this id for the device's own player.
  final void Function(String cardId) vote;

  /// Whether this device plays here.
  final bool Function() playsHere;

  /// Whether a vote tap would land now on this device.
  final bool Function() canVote;

  /// The device's own player's current pick (an index into the vote's options), or null.
  final int? Function() myPick;

  static bool _always() => true;
  static int? _noPick() => null;
}

/// Follows the night from the flow and the state, with no widget, and tells [home] when a map home starts, changes and
/// ends. The listeners close with [ref]. Nothing here changes the night: the flow's timers, the vote and the stop stay
/// in Dart as they are.
///
/// The map home shows (a City Rush night only) at each scoreboard until its stop starts, then again at the next game's
/// how-to card once that stop has ended. The stop itself is Flutter's. [home.endNight] runs when the night ends or is
/// abandoned.
///
/// [look] is the feed's `day` or `night`, fixed for the whole build (a measuring night sets it). Null (the default) follows
/// the night: each `init` carries `day` or `night` as the 2D map does for the coming game ([comingGameIsDayFor]).
///
/// An `input` from Godot (docs/godot-feed.md) reaches [taps], only when the same tap on the host screen would work;
/// with no [taps] every input is ignored. [resyncOn] names providers outside the night whose change makes the driver
/// read `voteHere` and `myPick` again (a hosting device's own pick).
void attachGodotHome(
  Ref ref,
  GodotMapHome home, {
  Duration waitTick = _defaultWaitTick,
  String? look,
  GodotTaps? taps,
  List<ProviderListenable<Object?>> resyncOn = const [],
}) {
  final driver = _Driver(ref, home, waitTick, look, taps);
  ref.onDispose(driver.dispose);
  void listen<T>(ProviderListenable<T> provider) => ref.listen<T>(provider, (_, _) => driver.sync());
  // What the device's own taps read (its pick) changes outside the night's state: a change there is read again.
  resyncOn.forEach(listen);
  listen(partyNightProvider);
  listen(cityNightProvider);
  // What the words and fields read: the roster (names, the own player), the settings' picker, the night's pick for the next
  // game and whether the final map shows.
  listen(gamePlayersProvider);
  listen(nightSettingsProvider);
  listen(nightPickProvider);
  listen(nightFinalProvider);
  listen(nightVoteProvider);
  listen(cityStopProvider);
  listen(nightFlowControllerProvider);
  listen(nightFlowEventProvider);
  // The Effects switch is read into the init's still flag, so a change is sent at once.
  listen(lookSettingsProvider);
  driver.sync();
}

final class _Driver {
  _Driver(this._ref, this._home, this._waitTick, this._look, this._taps) {
    if (_taps != null) _inputs = _home.reports.listen(_onReport);
  }

  final Ref _ref;
  final GodotMapHome _home;
  final Duration _waitTick;
  final String? _look;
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
          if (_shown && _startRule()) taps.start();
        case 'vote':
          final id = _voteCardAt(message.index, taps);
          if (id != null) taps.vote(id);
        case 'leave':
          if (_shown) _home.sendToBack();
      }
    } on Object catch (error) {
      developer.log('an input could not be run: $error', name: 'godot_feed');
    }
  }

  /// The one rule for the Start/Next button: whether the 2D button works now (a night that picks its next game, not over,
  /// at the how-to card, with no stop running; these are the checks night_map_home_screen.dart follows). It fills
  /// `startWords` and decides whether `start` and `next` are accepted.
  bool _startRule() {
    if (_ref.read(cityStopProvider) != null) return false;
    final night = _ref.read(partyNightProvider);
    if (night == null || night.isOver) return false;
    if (!nightPicksNextFor(_ref.read(nightSettingsProvider).picker)) return false;
    return mapHomeWaysOn(_ref.read(nightFlowControllerProvider), isOnTop: false);
  }

  /// The one rule for the vote: the vote is open and shown (the scoreboard's, not the how-to card's), the device plays
  /// here, and the device's own check says a vote would land. It fills `voteHere` and decides whether `vote` is accepted.
  bool _voteRule(GodotTaps taps) {
    if (!taps.playsHere() || !taps.canVote()) return false;
    if (_ref.read(nightFlowControllerProvider)?.flow.stage != NightStage.scoreboard) return false;
    final vote = _ref.read(nightVoteProvider);
    return vote != null && vote.isOpen;
  }

  /// The id of vote card [index] when the hosting device's own player may tap it now, else null: [_voteRule] holds and
  /// [index] is in the offered list.
  String? _voteCardAt(int? index, GodotTaps taps) {
    if (index == null || !_shown || !_voteRule(taps)) return null;
    final vote = _ref.read(nightVoteProvider)!;
    if (index < 0 || index >= vote.offered.length) return null;
    return vote.offered[index].id;
  }

  /// Whether this map home stays in 2D. A hand-pick night stays 2D on every device (the two game buttons lead on, and
  /// the TV's 3D view would cover them). Otherwise a hosting device stays in 2D once the night is over (Back to games);
  /// the TV has no taps, so it stays in 2D on the final map, where 2D's Back to games button is there. A hosting device
  /// also stays in 2D at the scoreboard of the night's last game, recorded or not: the scoreboard comes before the
  /// record, so night.isOver is still false there. The last scoreboard before the final stop has no button in 2D, so it
  /// stays in 3D on the TV.
  bool _staysTwoD(NightState night) {
    if (!nightPicksNextFor(_ref.read(nightSettingsProvider).picker)) return true;
    if (_taps != null) {
      final flow = _ref.read(nightFlowControllerProvider)?.flow;
      final lastScoreboard = flow != null && flow.stage == NightStage.scoreboard && flow.isLastRound;
      return night.isOver || lastScoreboard;
    }
    return _ref.read(nightFinalProvider);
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
        !stopActive &&
        !_staysTwoD(night) &&
        ((stage == NightStage.scoreboard && !_stopRan) || (stage == NightStage.howTo && _stopRan));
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
            options: [for (final v in vote.offered) variantLabel(v)],
            counts: [for (final v in vote.offered) vote.counts[v.id] ?? 0],
            leftMs: vote.secondsLeft * 1000,
          );
    // The how-to bar comes only with its Next card (the same condition _wordsOf uses for `next`), never alone.
    final FeedWait? wait;
    if (inHowTo && nightPicksNextFor(_ref.read(nightSettingsProvider).picker)) {
      final total = flow.pacing.howTo.inMilliseconds;
      if (!_shown) _waitLeftMs = total;
      wait = FeedWait(totalMs: total, leftMs: _waitLeftMs);
    } else if (feedVote != null) {
      wait = FeedWait(totalMs: voteDuration.inMilliseconds, leftMs: feedVote.leftMs);
    } else {
      wait = null;
    }
    final cityPayload = cityMessage.toPayload();
    final isFinal = _ref.read(nightFinalProvider);
    final title = mapHomeTitle(isFinal: isFinal, game: night.round, games: city.rules.nightGames);
    final words = _wordsOf(night, city, isFinal: isFinal, inHowTo: inHowTo, wait: wait);
    // What Godot may offer is what its input would be accepted for: the same rule functions as the input path.
    final taps = _taps;
    String? startWords;
    bool? voteHere;
    int? myPick;
    if (taps != null) {
      try {
        if (inHowTo && _startRule()) startWords = MapHomeText.startGame(night.round + 1);
        voteHere = !inHowTo && _voteRule(taps);
        if (feedVote != null) myPick = taps.myPick();
      } on Object catch (error) {
        developer.log('a tap rule could not be read: $error', name: 'godot_feed');
        voteHere = false;
      }
    }
    final init = _initOf(city.playerIds, city, night);
    final key = jsonEncode([
      init.toJson(),
      cityPayload,
      feedVote?.toJson(),
      wait?.toJson(),
      title,
      words.line,
      words.fields.toJson(),
      startWords,
      voteHere,
      myPick,
    ]);
    if (!_shown) {
      _shown = true;
      _started = true;
      _lastSent = key;
      unawaited(
        _home
            .enterHome(
              init: init,
              city: cityPayload,
              vote: feedVote,
              wait: wait,
              title: title,
              line: words.line,
              startWords: startWords,
              voteHere: voteHere,
              myPick: myPick,
              fields: words.fields,
            )
            .catchError((Object _) {}),
      );
    } else if (key != _lastSent) {
      _lastSent = key;
      _home.update(
        init: init,
        city: cityPayload,
        vote: feedVote,
        wait: wait,
        title: title,
        line: words.line,
        startWords: startWords,
        voteHere: voteHere,
        myPick: myPick,
        fields: words.fields,
      );
    }
    if (inHowTo) {
      _waitTimer ??= Timer.periodic(_waitTick, (_) => _tickWait());
    } else {
      _stopWaitTimer();
    }
  }

  /// What the 2D map home writes, from the same functions it calls (docs/godot-feed.md): the header's line (TV only) and
  /// the optional fields. Reads the night and the providers; changes nothing and makes no pick.
  ({String? line, FeedHomeFields fields}) _wordsOf(
    NightState night,
    CityNight city, {
    required bool isFinal,
    required bool inHowTo,
    required FeedWait? wait,
  }) {
    final roster = _ref.read(gamePlayersProvider);
    final isTv = _taps == null;
    // map_home_stage.dart: the vote strip stands in the banner's slot while a vote's state is there (not on the final map).
    final vote = _ref.read(nightVoteProvider);
    final isVoting = !isFinal && vote != null;
    // The TV's vote strip stands on the scoreboard only (not the how-to card, not the final map), as 2D's strip does.
    final stripVote = isTv && !inHowTo && !isFinal ? vote : null;
    String? line;
    var lastGame = false;
    String? lastRound;
    if (isTv) {
      final outcome = isFinal ? finalOutcome(night, city, roster) : null;
      final header = mapHomeHeaderLine(
        outcome: outcome,
        isVoting: isVoting,
        isNextRoundTheLast: night.isNextRoundTheLast,
      );
      line = header.line;
      lastGame = header.lastGame;
      // The chip is built unless the vote strip stands in its slot.
      // The words 2D's NightLastRoundBanner(cityRush: true) draws.
      if (!isVoting && night.isNextRoundTheLast) lastRound = NightText.lastGameBanner;
    }
    final me = isTv ? null : roster.where(isOnHostScreen).firstOrNull;
    FeedNext? next;
    if (inHowTo && nightPicksNextFor(_ref.read(nightSettingsProvider).picker)) {
      final round = night.round + 1;
      final pick = _ref.read(nightPickProvider);
      String? startsIn;
      if (!isTv && wait != null && wait.totalMs > 0) {
        final filled = 1 - wait.leftMs / wait.totalMs;
        startsIn = MapHomeText.startsIn(mapHomeSecondsLeft(Duration(milliseconds: wait.totalMs), filled));
      }
      next = FeedNext(
        round: MapHomeText.roundLine(round),
        text: nextGameWords(pick?.round == round ? pick : null) ?? MapHomeText.nextVoteWinner,
        startsIn: startsIn,
      );
    }
    final structures = city.structures;
    final gate = city.board.gate;
    return (
      line: line,
      fields: FeedHomeFields(
        lastGame: lastGame,
        lastRound: lastRound,
        standings: [
          for (final s in cityStandings(citySnapshot(city)))
            FeedStanding(id: s.playerId, rank: s.rank, toGo: s.tilesToGo, bolts: s.bolts),
        ],
        me: me == null ? null : FeedMe(id: me.id, words: MapShopText.bolts(city.bolts(me.id))),
        next: next,
        structures: structures.isEmpty
            ? null
            : [
                for (final s in structures)
                  FeedStructure(id: s.ownerId, kind: s.kind.name, gx: s.cell.gx, gy: s.cell.gy),
              ],
        // city_overlay_painter.dart draws the gate's tag only for an open bridge.
        bridge: gate != null && city.board.gateOpen ? FeedBridge(open: true, words: cityGateWords(true)) : null,
        voteStrip: stripVote == null ? null : _voteStripOf(stripVote),
      ),
    );
  }

  /// The TV's vote strip, the words 2D's MapHomeVoteStrip draws: while the vote is open the call to vote, the seconds left
  /// and the offered games; once it has settled the winner, "by luck" when no one or a tie chose it. Same words and join as 2D.
  FeedVoteStrip _voteStripOf(NightVoteState vote) {
    final result = vote.result;
    if (result != null) {
      final name = variantLabel(result.variant);
      return FeedVoteStrip.settled(result: result.byChance ? VoteText.byChance(name) : VoteText.wins(name));
    }
    return FeedVoteStrip.open(
      words: VoteText.voteNow,
      seconds: VoteText.secondsLeft(vote.secondsLeft),
      games: offeredVariantLabels(vote.offered),
    );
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

  FeedInit _initOf(List<String> nightIds, CityNight city, NightState night) {
    final look =
        _look ??
        (comingGameIsDayFor(_ref.read(lookSettingsProvider), city, _ref.read(lookClockProvider)()) ? 'day' : 'night');
    final roster = _ref.read(gamePlayersProvider);
    final players = <FeedPlayer>[];
    for (var seat = 0; seat < nightIds.length; seat++) {
      final p = _playerOf(nightIds[seat], roster, night);
      if (p != null) {
        players.add(FeedPlayer(id: p.id, name: NightText.playerName(p.nickname, p.number), color: p.color, seat: seat));
      }
    }
    return FeedInit(
      look: look,
      lightsPer: 2,
      headlights: false,
      players: players,
      districts: cityDistrictNames,
      still: _stillNow(),
    );
  }

  /// The player behind a token: the roster when they are in it, else what the night remembers of them, so a phone that
  /// dropped out keeps its name, color and seat. Null for an id the night has never met.
  GamePlayer? _playerOf(String id, List<GamePlayer> roster, NightState night) {
    for (final p in roster) {
      if (p.id == id) return p;
    }
    final seen = night.seen[id];
    if (seen == null) return null;
    return GamePlayer(id: id, number: seen.number, nickname: seen.nickname, character: seen.character);
  }

  /// The 2D map stands still when it has no life, the system asks for calm, or Effects is off (city_map_view.dart).
  bool _stillNow() =>
      !_ref.read(cityLifeProvider) || _ref.read(systemCalmProvider)() || !_ref.read(lookSettingsProvider).effects;
}
