import 'dart:async';

import 'package:protocol/protocol.dart';

/// What the TV sends for the phone's screens: haptic events, rating prompts,
/// the game's controls, its status panel and (M12) the game itself for a
/// phone that shows it (internal).
///
/// The client owns it for the app's whole life, so the streams stay open
/// across reconnects.
final class ClientControls {
  final _haptics = StreamController<HapticEventMessage>.broadcast();
  final _ratingAsks = StreamController<RatingAskMessage>.broadcast();
  final _layouts = StreamController<GameLayoutMessage>.broadcast();
  final _statuses = StreamController<StatusMessage>.broadcast();
  final _views = StreamController<ViewEvent>.broadcast();
  final _nightEnds = StreamController<NightEndMessage>.broadcast();
  final _choices = StreamController<ChoicesMessage>.broadcast();
  final _choicesEnds = StreamController<ChoicesEndMessage>.broadcast();
  final _openings = StreamController<OpeningMessage>.broadcast();
  final _cities = StreamController<CityStateMessage>.broadcast();
  GameLayoutMessage _layout = GameLayoutMessage.standard();
  StatusMessage _status = StatusMessage.hidden();
  int _hapticsReceived = 0;

  /// Haptic events from the TV (M5), only while paired.
  Stream<HapticEventMessage> get hapticEvents => _haptics.stream;

  /// Haptic events received since the app started, for Diagnostics.
  int get hapticsReceived => _hapticsReceived;

  /// The game's controls for this phone (M10): labels, hidden buttons and
  /// allowed modes. Back to standard when the connection ends.
  GameLayoutMessage get layout => _layout;

  Stream<GameLayoutMessage> get layouts => _layouts.stream;

  /// The game's status panel for this phone (M10), hidden when there is none.
  StatusMessage get status => _status;

  Stream<StatusMessage> get statuses => _statuses.stream;

  /// Rating prompts from the TV (M9), only while paired.
  Stream<RatingAskMessage> get ratingAsks => _ratingAsks.stream;

  /// The game as this phone sees it (M12), for a phone that listed
  /// [Capability.view], only while paired.
  Stream<ViewEvent> get views => _views.stream;

  /// The night's final awards and standings from the TV (M16 bugs4), only while
  /// paired and only to a phone that listed [Capability.night].
  Stream<NightEndMessage> get nightEnds => _nightEnds.stream;

  /// Choice rounds from the TV (M17), only while paired and only to a phone that listed [Capability.choices].
  Stream<ChoicesMessage> get choices => _choices.stream;

  /// The end of a choice round from the TV (M17), with the same limits as [choices].
  Stream<ChoicesEndMessage> get choicesEnds => _choicesEnds.stream;

  /// The opening of a City Rush night from the TV (opening1b), only while paired and only to a phone that listed
  /// [Capability.opening]. A message that did not decode never gets here.
  Stream<OpeningMessage> get openings => _openings.stream;

  /// The city map's state from the TV (opening1b), with the same limits as [openings] for [Capability.city].
  Stream<CityStateMessage> get cities => _cities.stream;

  /// Hands [event] to the haptic listeners and counts it.
  void addHaptic(HapticEventMessage event) {
    _hapticsReceived++;
    if (!_haptics.isClosed) _haptics.add(event);
  }

  /// Hands [ask] to the rating listeners.
  void addRatingAsk(RatingAskMessage ask) {
    if (!_ratingAsks.isClosed) _ratingAsks.add(ask);
  }

  void setLayout(GameLayoutMessage layout) {
    if (layout == _layout) return;
    _layout = layout;
    if (!_layouts.isClosed) _layouts.add(layout);
  }

  void setStatus(StatusMessage status) {
    if (status == _status) return;
    _status = status;
    if (!_statuses.isClosed) _statuses.add(status);
  }

  /// Hands [end] to the night listeners.
  void addNightEnd(NightEndMessage end) {
    if (!_nightEnds.isClosed) _nightEnds.add(end);
  }

  /// Hands [round] to the choice listeners.
  void addChoices(ChoicesMessage round) {
    if (!_choices.isClosed) _choices.add(round);
  }

  /// Hands [end] to the choice-end listeners.
  void addChoicesEnd(ChoicesEndMessage end) {
    if (!_choicesEnds.isClosed) _choicesEnds.add(end);
  }

  /// Hands [opening] to the opening listeners.
  void addOpening(OpeningMessage opening) {
    if (!_openings.isClosed) _openings.add(opening);
  }

  /// Hands [city] to the city listeners.
  void addCity(CityStateMessage city) {
    if (!_cities.isClosed) _cities.add(city);
  }

  /// Hands [start] to the view listeners.
  void addViewStart(ViewStartMessage start) {
    if (!_views.isClosed) _views.add(ViewStarted(start));
  }

  /// Hands [frame] to the view listeners, with [arrivedAtMs]: this phone's
  /// clock when it handled the message, which the playout delay is measured
  /// on (m12 §4).
  void addViewFrame(FrameMessage frame, {required int arrivedAtMs}) {
    if (!_views.isClosed) _views.add(ViewFrame(frame, arrivedAtMs));
  }

  /// Hands [end] to the view listeners.
  void addViewEnd(ViewEndMessage end) {
    if (!_views.isClosed) _views.add(ViewEnded(end));
  }

  /// Hands [away] to the view listeners, with [arrivedAtMs]: this phone's
  /// clock when it handled the message, which the countdown runs from.
  void addHostAway(HostAwayMessage away, {required int arrivedAtMs}) {
    if (!_views.isClosed) _views.add(HostAway(away.secondsLeft, arrivedAtMs));
  }

  /// Hands the host's return to the view listeners.
  void addHostBack() {
    if (!_views.isClosed) _views.add(const HostBack());
  }

  /// Hands [away] to the view listeners, with [arrivedAtMs]: this phone's
  /// clock when it handled the message, which the countdown runs from.
  void addPlayerAway(PlayerAwayMessage away, {required int arrivedAtMs}) {
    if (!_views.isClosed) {
      _views.add(PlayerAway(away.playerId, away.number, away.secondsLeft, arrivedAtMs));
    }
  }

  /// Hands the end of a player's wait to the view listeners.
  void addPlayerBack(PlayerBackMessage back) {
    if (!_views.isClosed) _views.add(PlayerBack(back.playerId));
  }

  /// A new connection starts with the usual buttons and no panel; the game
  /// sends its own again.
  void reset() {
    setLayout(GameLayoutMessage.standard());
    setStatus(StatusMessage.hidden());
  }

  /// Closes every stream. Nothing else may use this object afterwards.
  Future<void> close() async {
    await _haptics.close();
    await _ratingAsks.close();
    await _layouts.close();
    await _statuses.close();
    await _views.close();
    await _nightEnds.close();
    await _choices.close();
    await _choicesEnds.close();
    await _openings.close();
    await _cities.close();
  }
}

/// What a phone that shows the game receives (M12), in the order the host
/// sent it.
sealed class ViewEvent {
  const ViewEvent();
}

/// The host started showing a game: the game's module, snapshot version,
/// setup and frame rate.
final class ViewStarted extends ViewEvent {
  const ViewStarted(this.start);

  final ViewStartMessage start;
}

/// One step of the game. [arrivedAtMs] is this phone's clock when the message
/// was handled (m12 §4): the playout delay and `frame_jitter` are measured
/// against it.
final class ViewFrame extends ViewEvent {
  const ViewFrame(this.frame, this.arrivedAtMs);

  final FrameMessage frame;
  final int arrivedAtMs;
}

/// The host stopped showing the game, with the reason.
final class ViewEnded extends ViewEvent {
  const ViewEnded(this.end);

  final ViewEndMessage end;
}

/// The host is away for a while (m12 §2.10): its app went to the background,
/// the screen locked, or a pause menu is open.
final class HostAway extends ViewEvent {
  const HostAway(this.secondsLeft, this.arrivedAtMs);

  /// How long the round still runs, in seconds, from [arrivedAtMs]: the phone
  /// counts down to it and then keeps the words without a number.
  final int secondsLeft;

  /// This phone's clock when the message was handled: the countdown runs from
  /// it, so a late arrival doesn't lengthen the wait.
  final int arrivedAtMs;
}

/// The host is back, so the game goes on.
final class HostBack extends ViewEvent {
  const HostBack();
}

/// A player's phone dropped and the round waits for them (m12 bug 1107d).
final class PlayerAway extends ViewEvent {
  const PlayerAway(this.playerId, this.number, this.secondsLeft, this.arrivedAtMs);

  /// The player's ID: the host keys a frame's roster and acks by it.
  final String playerId;

  /// The player's number, from 1, as it shows on the phone and the host.
  final int number;

  /// How long the round still waits for them, in seconds, from
  /// [arrivedAtMs].
  final int secondsLeft;

  /// This phone's clock when the message was handled: the countdown runs from
  /// it, so a late arrival doesn't lengthen the wait.
  final int arrivedAtMs;
}

/// The player is back, or the grace is over and the round went on without
/// them (m12 bug 1107d).
final class PlayerBack extends ViewEvent {
  const PlayerBack(this.playerId);

  /// The player's ID, as in [PlayerAway].
  final String playerId;
}
