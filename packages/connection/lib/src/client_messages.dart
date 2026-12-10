import 'package:protocol/protocol.dart';

import 'client_controls.dart';
import 'client_host.dart';
import 'client_input.dart';
import 'client_metrics.dart';
import 'client_types.dart';
import 'rtt.dart';

/// The messages from the TV, as they arrive on one channel (internal).
///
/// It holds no state of its own: the channel it was made for is gone when it
/// is, and everything else belongs to the client ([ClientHost]) or to the
/// helpers it was given.
final class ClientMessages {
  ClientMessages(
    this._host, {
    required this._rtt,
    required this._controls,
    required this._input,
    required this._metrics,
  });

  static const _codec = MessageCodec();

  final ClientHost _host;
  final RttWindow _rtt;
  final ClientControls _controls;
  final ClientInput _input;
  final MetricsOutbox _metrics;

  /// Takes one text frame from the TV. A binary frame never gets here: the
  /// channel closes it as a protocol error.
  void onData(String data) {
    final message = _decode(data);
    if (message == null) return;

    switch (message) {
      case PingMessage():
        _host.send(PongMessage.answering(message, atMs: _host.nowMs));
      case PongMessage():
        _onPong(message);
      case WelcomeMessage():
        _onWelcome(message);
      case PairResultMessage():
        _onPairResult(message);
      case MetricsAckMessage():
        _metrics.acknowledge(message);
      case HapticEventMessage() || PlayerMessage() || RatingAskMessage() || GameLayoutMessage() || StatusMessage():
        _onControlMessage(message);
      case ChoicesMessage() || ChoicesEndMessage():
        _onControlMessage(message);
      case OpeningMessage() || CityStateMessage():
        _onControlMessage(message);
      case ViewStartMessage() ||
          FrameMessage() ||
          ViewEndMessage() ||
          HostAwayMessage() ||
          HostBackMessage() ||
          PlayerAwayMessage() ||
          PlayerBackMessage():
        _onViewEvent(message);
      case PlayersMessage():
        _onPlayers(message);
      case NightEndMessage():
        // Only while paired, as the players list is: a TV we are not paired with says nothing about the night.
        if (_host.snapshot.isConnected) _controls.addNightEnd(message);
      // Messages a phone sends itself (a TV never sends them to a phone): a phone ignores them if they come back.
      case HelloMessage() ||
          PairRequestMessage() ||
          InputStateMessage() ||
          MetricsMessage() ||
          RatingMessage() ||
          StatsShareMessage() ||
          SetCharacterMessage() ||
          ChoicePickMessage() ||
          OpeningNextMessage() ||
          OpeningSkipMessage():
        _host.log('Ignoring unexpected ${message.type} from the screen');
    }
  }

  /// True while this phone shows the game (M12): paired, and its identity
  /// listed [Capability.view].
  bool get _showsView => _host.snapshot.isConnected && _host.identity.capabilities.contains(Capability.view);

  /// A message about this phone's controls (M5, M9, M10): haptics, its player,
  /// a rating prompt, the game's layout and its status panel.
  void _onControlMessage(Message message) {
    final snapshot = _host.snapshot;
    switch (message) {
      case HapticEventMessage():
        // Only while paired: a TV we are not paired with has no business here.
        if (snapshot.isConnected) _controls.addHaptic(message);
      case PlayerMessage():
        if (!snapshot.isConnected) return;
        if (snapshot.player != message.number || snapshot.character != message.character) {
          _host.log('The screen made this phone player ${message.number}');
          _host.setSnapshot(snapshot.copyWith(player: message.number, character: message.character));
        }
      case RatingAskMessage():
        if (snapshot.isConnected && _host.identity.capabilities.contains(Capability.rating)) {
          _controls.addRatingAsk(message);
        }
      case GameLayoutMessage():
        if (snapshot.isConnected && _host.identity.capabilities.contains(Capability.layout)) {
          _controls.setLayout(message);
        }
      case StatusMessage():
        if (snapshot.isConnected && _host.identity.capabilities.contains(Capability.status)) {
          _controls.setStatus(message);
        }
      case ChoicesMessage():
        if (snapshot.isConnected && _host.identity.capabilities.contains(Capability.choices)) {
          _controls.addChoices(message);
        }
      case ChoicesEndMessage():
        if (snapshot.isConnected && _host.identity.capabilities.contains(Capability.choices)) {
          _controls.addChoicesEnd(message);
        }
      case OpeningMessage():
        if (snapshot.isConnected && _host.identity.capabilities.contains(Capability.opening)) {
          _controls.addOpening(message);
        }
      case CityStateMessage():
        if (snapshot.isConnected && _host.identity.capabilities.contains(Capability.city)) {
          _controls.addCity(message);
        }
      default:
    }
  }

  /// Who wears what (M16 identity): the host's list of the players, kept for
  /// the lobby list and the result card. Only while paired — a host this phone
  /// hasn't joined says nothing about its players — and the newest list
  /// replaces the last, as a player who leaves goes with it. A host one build
  /// older sends none, so the list stays empty and each player shows the
  /// default of their number.
  void _onPlayers(PlayersMessage message) {
    if (!_host.snapshot.isConnected) return;
    _host.setSnapshot(_host.snapshot.copyWith(players: message.players));
  }

  /// A message about the game this phone shows (M12): dropped unless it shows
  /// the game.
  void _onViewEvent(Message message) {
    if (!_showsView) return;
    switch (message) {
      case ViewStartMessage():
        _controls.addViewStart(message);
      case FrameMessage():
        _controls.addViewFrame(message, arrivedAtMs: _host.nowMs);
      case ViewEndMessage():
        _controls.addViewEnd(message);
      case HostAwayMessage():
        _controls.addHostAway(message, arrivedAtMs: _host.nowMs);
      case HostBackMessage():
        _controls.addHostBack();
      case PlayerAwayMessage():
        _controls.addPlayerAway(message, arrivedAtMs: _host.nowMs);
      case PlayerBackMessage():
        _controls.addPlayerBack(message);
      default:
    }
  }

  /// The decoded message, or null when it was bad (the client gives up then)
  /// or an optional type this phone doesn't know.
  Message? _decode(String data) {
    try {
      return _codec.decode(data);
    } on ProtocolVersionMismatch catch (e) {
      _host.log('The screen uses protocol v${e.actual}, this phone uses v${e.expected}');
      _host.giveUp(
        ClientProblem.versionMismatch,
        'Screen protocol v${e.actual}, phone v${e.expected}',
        closeCode: CloseCodes.versionMismatch,
      );
    } on ProtocolFormatException catch (e) {
      _host.log('Bad message from the screen: ${e.message}');
      _host.giveUp(ClientProblem.protocolError, e.message, closeCode: CloseCodes.protocolError);
    }
    return null;
  }

  void _onPong(PongMessage message) {
    final now = _host.nowMs;
    final rtt = now - message.sentAtMs;
    if (rtt >= 0 && _host.snapshot.isConnected) {
      _rtt.add(now, rtt);
      _host.setSnapshot(_host.snapshot.copyWith(rttMs: rtt, rttStats: _rtt.summary(now)));
    }
  }

  void _onWelcome(WelcomeMessage welcome) {
    _host.welcomed = true;
    // Trust the host's own ID over the advertised one: tokens are saved by it.
    final target = _host.snapshot.target!.copyWith(hostId: welcome.hostId);
    _host.setSnapshot(
      _host.snapshot.copyWith(target: target, hostName: welcome.hostName, hostCapabilities: welcome.capabilities),
    );
    _host.log(
      'Welcome from ${welcome.hostName} (Thumb Party TV app ${welcome.appVersion}'
      '${welcome.capabilities.isEmpty ? '' : ', supports ${welcome.capabilities.join(', ')}'})',
    );

    final code = _host.takePendingCode();
    final token = _host.tokenFor(welcome.hostId);
    if (code != null) {
      _host.log('Sending pairing code');
      _host.send(PairRequestMessage(code: code));
      _host.setSnapshot(_host.snapshot.copyWith(status: ClientStatus.pairing));
    } else if (token != null) {
      _host.log('Using the saved pairing');
      _host.send(PairRequestMessage(token: token));
    } else {
      _host.setSnapshot(_host.snapshot.copyWith(status: ClientStatus.waitingForCode));
    }
  }

  void _onPairResult(PairResultMessage result) {
    final snap = _host.snapshot;
    final hostId = snap.target!.hostId!;
    if (result.ok) {
      _host.saveToken(hostId, result.token!);
      _host.everPaired = true;
      _host.log('Paired with ${snap.hostLabel}');
      _host.setSnapshot(
        snap.copyWith(status: ClientStatus.connected, problem: null, detail: null, attempt: 0, osErrorCode: null),
      );
      // The TV starts each connection with nothing pressed. Tell it what is
      // held right now (also after a reconnect).
      _host.send(_input.nextState(_host.nowMs));
      _resendMetrics();
      // The TV counts a player it never hears from as not sharing (sentry1
      // stats option B), so every pairing states the answer again.
      if (_host.statsShare case final share?) _host.send(StatsShareMessage(share: share));
      return;
    }
    switch (result.failure!) {
      case PairFailure.unknownToken:
        _host.log('The screen no longer knows this phone, the code is needed again');
        _host.saveToken(hostId, null);
        _host.everPaired = false;
        _host.setSnapshot(snap.copyWith(status: ClientStatus.waitingForCode, problem: ClientProblem.pairingForgotten));
      case PairFailure.wrongCode:
        _host.log('Wrong pairing code');
        _host.dropChannel(); // The host closes it anyway. A new code reconnects.
        _host.setSnapshot(snap.copyWith(status: ClientStatus.waitingForCode, problem: ClientProblem.wrongCode));
      case PairFailure.tooManyAttempts:
        _host.log('Too many wrong codes, the screen shows a new one');
        _host.dropChannel();
        _host.setSnapshot(snap.copyWith(status: ClientStatus.waitingForCode, problem: ClientProblem.tooManyAttempts));
    }
  }

  /// After pairing: everything the TV hasn't acknowledged yet.
  void _resendMetrics() {
    if (!_host.hostTakesMetrics) return;
    var sent = 0;
    for (final batch in _metrics.unacknowledged) {
      _host.send(batch);
      sent++;
    }
    if (sent > 0) _host.log('Metrics: sent $sent waiting segment${sent == 1 ? '' : 's'} again');
  }
}
