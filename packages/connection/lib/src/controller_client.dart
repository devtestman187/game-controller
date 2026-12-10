import 'dart:async';
import 'dart:math';

import 'package:protocol/protocol.dart';

import 'client_connection.dart';
import 'client_controls.dart';
import 'client_host.dart';
import 'client_input.dart';
import 'client_messages.dart';
import 'client_metrics.dart';
import 'client_types.dart';
import 'client_viewer.dart';
import 'controller_identity.dart';
import 'host_address.dart';
import 'log.dart';
import 'rtt.dart';
import 'transport/connector.dart';
import 'viewer_stats.dart';

part 'controller_client_host.dart';
part 'controller_client_tokens.dart';

/// The phone's side of the connection: connects to a host, pairs with the
/// code (or a saved token), keeps heartbeats going and reconnects on its own
/// after a drop.
class ControllerClient {
  ControllerClient({
    required this.identity,
    required this._connector,
    Map<String, String> tokens = const {},
    this.onTokenChanged,
    this.heartbeatInterval = const Duration(seconds: 1),
    this.heartbeatTimeout = const Duration(seconds: 4),
    this.retryDelays = const [
      Duration(milliseconds: 250),
      Duration(milliseconds: 500),
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 3),
    ],
    LogSink? log,
    DateTime Function()? wallClock,
  }) : _wallClock = wallClock ?? DateTime.now,
       _tokens = Map.of(tokens),
       // Only a phone that listed view measures the game (m12 §4).
       _viewer = identity.capabilities.contains(Capability.view) ? ClientViewer() : null,
       _log = log ?? noLog;

  /// Who this phone is. Can change (the device details load a moment after
  /// launch); the next hello uses the new one.
  ControllerIdentity identity;

  /// Called when a host issues a pairing token (or forgets one, with null),
  /// so the app can save it and reconnect without a code after a restart.
  final void Function(String hostId, String? token)? onTokenChanged;

  final Duration heartbeatInterval;

  /// The connection counts as dropped after this long without any message.
  final Duration heartbeatTimeout;

  /// Wait before each reconnect attempt. The last value repeats forever.
  final List<Duration> retryDelays;

  /// At most this many metrics segments wait for an ack. The oldest go first.
  static const maxOutbox = MetricsOutbox.maxOutbox;

  /// How a channel to the host is opened: a WebSocket on the LAN, or the
  /// link to the host phone's own player (D1).
  final Connector _connector;

  /// Wall-clock time, replaced in tests to act out a sleeping phone.
  final DateTime Function() _wallClock;
  final Map<String, String> _tokens;
  final LogSink _log;
  final _clock = Stopwatch()..start();
  final _changes = StreamController<ClientSnapshot>.broadcast();
  final _controls = ClientControls();
  final _input = ClientInput();
  final _metrics = MetricsOutbox();
  final _rtt = RttWindow();

  /// What this phone measures while it shows the game (m12 §4); null without the capability.
  final ClientViewer? _viewer;

  ClientSnapshot _snap = const ClientSnapshot(status: ClientStatus.idle);

  /// The channel's and the handlers' view of this client, made on first use.
  ClientHost? _clientHost;

  /// The channel to the host; it outlives reconnects, so its counters do too.
  ClientConnection? _channel;
  bool _everPaired = false;
  bool _welcomed = false;
  String? _pendingCode;
  Timer? _retry;

  ClientHost get _host => _clientHost ??= _ClientHost(this);

  ClientConnection get _connection => _channel ??= ClientConnection(
    _host,
    heartbeatInterval: heartbeatInterval,
    heartbeatTimeout: heartbeatTimeout,
    connector: _connector,
    wallClock: _wallClock,
  );

  ClientSnapshot get snapshot => _snap;

  Stream<ClientSnapshot> get changes => _changes.stream;

  /// Saved pairing tokens by host ID.
  Map<String, String> get tokens => Map.unmodifiable(_tokens);

  /// Input states sent since the app started, for Diagnostics.
  int get inputsSent => _input.statesSent;

  /// Haptic events from the TV (M5), only while paired.
  Stream<HapticEventMessage> get hapticEvents => _controls.hapticEvents;

  /// Haptic events received since the app started, for Diagnostics.
  int get hapticsReceived => _controls.hapticsReceived;

  /// The game's controls for this phone (M10): labels, hidden buttons and
  /// allowed modes. Back to standard when the connection ends.
  GameLayoutMessage get layout => _controls.layout;

  Stream<GameLayoutMessage> get layouts => _controls.layouts;

  /// The game's status panel for this phone (M10), hidden when there is none.
  StatusMessage get status => _controls.status;

  Stream<StatusMessage> get statuses => _controls.statuses;

  /// Rating prompts from the TV (M9), only while paired.
  Stream<RatingAskMessage> get ratingAsks => _controls.ratingAsks;

  /// The game as this phone sees it (M12): the start, the frames with their
  /// arrival times and the end, for a phone that listed [Capability.view].
  Stream<ViewEvent> get view => _controls.views;

  /// The night's final awards and standings (M16 bugs4), for a phone that
  /// listed [Capability.night], only while paired.
  Stream<NightEndMessage> get nightEnds => _controls.nightEnds;

  /// Choice rounds from the TV (M17), for a phone that listed [Capability.choices], only while paired.
  Stream<ChoicesMessage> get choices => _controls.choices;

  /// The end of each choice round (M17), with the same limits as [choices].
  Stream<ChoicesEndMessage> get choicesEnds => _controls.choicesEnds;

  /// The opening of a City Rush night (opening1b), for a phone that listed [Capability.opening], only while paired.
  Stream<OpeningMessage> get openings => _controls.openings;

  /// The city map's state (opening1b), for a phone that listed [Capability.city], with the same limits.
  Stream<CityStateMessage> get cities => _controls.cities;

  /// The viewer's measurements since its last metrics batch (m12 §4, §6):
  /// `FrameView` or `SimView` feeds them; null without [Capability.view].
  ViewerStats? get viewerStats => _viewer?.stats;

  /// Metrics segments waiting for the TV to acknowledge them.
  int get metricsWaiting => _metrics.waiting;

  /// Whether the connected host takes metrics batches.
  bool get hostTakesMetrics => _snap.isConnected && _snap.hostCapabilities.contains(Capability.metrics);

  /// Queues a metrics batch (M9) and sends it if the host takes metrics.
  /// Only the newest batch of each segment is kept; unacknowledged ones go
  /// again after every reconnect, so nothing is lost while Wi-Fi is off.
  void sendMetrics(MetricsMessage batch) {
    final measured = _viewer?.withSamples(batch) ?? batch;
    switch (_metrics.add(measured)) {
      case OutboxResult.ignored:
        return;
      case OutboxResult.droppedOldest:
        _log('Metrics: dropped the oldest unsent segment (more than $maxOutbox waiting)');
      case OutboxResult.kept:
    }
    if (hostTakesMetrics) _send(measured);
  }

  /// Answers a rating prompt (M9). Sent only if connected.
  void sendRating(RatingMessage rating) {
    if (_snap.isConnected && _snap.hostCapabilities.contains(Capability.rating)) _send(rating);
  }

  /// Sends this player's pick in a choice round (M17). Sent only if connected and the host listed
  /// [Capability.choices]; a pick that is not locked can still be changed until the round ends.
  void sendChoicePick(ChoicePickMessage pick) {
    if (_snap.isConnected && _snap.hostCapabilities.contains(Capability.choices)) _send(pick);
  }

  /// Tells the host this player tapped Next on the opening's guide cards (polish B1). Sent only if connected and
  /// this phone listed [Capability.opening]; each call sends one message.
  void sendOpeningNext() {
    if (_snap.isConnected && identity.capabilities.contains(Capability.opening)) _send(const OpeningNextMessage());
  }

  /// Tells the host this player tapped Skip on the opening's guide (polish F1). Sent only if connected and this phone
  /// listed [Capability.opening]; each call sends one message.
  void sendOpeningSkip() {
    if (_snap.isConnected && identity.capabilities.contains(Capability.opening)) _send(const OpeningSkipMessage());
  }

  /// Whether this phone's player shares their stats (sentry1 stats option B),
  /// or null until the app has an answer: nothing is sent then, and the host
  /// counts the player as not sharing.
  bool? get statsShare => _statsShare;
  bool? _statsShare;

  /// Tells the host whether this phone's player shares their stats. Sent at
  /// once while paired, and again after every pairing, a reconnect too; a host
  /// that hears nothing counts the player as not sharing.
  void setStatsShare(bool share) {
    _statsShare = share;
    if (_snap.isConnected) _send(StatsShareMessage(share: share));
  }

  /// Sets the controller's input and sends it if connected. While not
  /// connected it's kept and sent as soon as pairing completes, so a button
  /// held through a reconnect still counts and a released one is released.
  /// [ax] and [ay] are the gyro tilt (-1 to 1), null outside gyro mode.
  /// [left] and [right] are the analog sticks, null outside stick mode.
  void sendInput(
    Set<ControllerButton> buttons, {
    int dx = 0,
    int dy = 0,
    double? ax,
    double? ay,
    ({double x, double y})? left,
    ({double x, double y})? right,
  }) {
    _input.remember(buttons, dx: dx, dy: dy, ax: ax, ay: ay, left: left, right: right);
    if (_snap.isConnected) _send(_input.nextState(nowMs));
  }

  /// Connects to [target]. If [code] is given it's sent right away;
  /// otherwise a saved token is used, or the status becomes
  /// [ClientStatus.waitingForCode].
  void connect(HostAddress target, {String? code}) {
    _teardown();
    _rtt.clear();
    final session = _connection.startSession();
    _everPaired = false;
    _pendingCode = code;
    _set(ClientSnapshot(status: ClientStatus.connecting, target: target));
    _open(session);
  }

  /// Sends the code the user typed. Reconnects first if the host closed the
  /// connection after a wrong code.
  void submitCode(String code) {
    if (_snap.target == null) return;
    final channel = _connection;
    _retry?.cancel();
    if (channel.hasChannel && _welcomed) {
      _log('Sending pairing code');
      _send(PairRequestMessage(code: code));
      _set(_snap.copyWith(status: ClientStatus.pairing, problem: null, detail: null));
    } else {
      _pendingCode = code;
      _set(_snap.copyWith(status: ClientStatus.pairing, problem: null, detail: null));
      if (!channel.hasChannel && !channel.isOpening) _open(channel.session);
    }
  }

  /// Uses a host's new address (found by discovery) for the next attempts,
  /// if it's the same host as the current target.
  void updateAddress(HostAddress found) {
    final target = _snap.target;
    if (target == null || !target.sameHostAs(found)) return;
    if (target.port == found.port && sameStrings(target.addresses, found.addresses)) return;
    _log('${found.label} is now at ${found.display}');
    _set(_snap.copyWith(target: found.copyWith(name: found.name ?? target.name)));
    // Waiting for the next attempt at the old address helps no one.
    if (_snap.status == ClientStatus.reconnecting) retryNow();
  }

  /// Tries a pending reconnect now instead of waiting for its timer.
  void retryNow() {
    final channel = _connection;
    if (_snap.status != ClientStatus.reconnecting || channel.hasChannel || channel.isOpening) return;
    _retry?.cancel();
    _retry = null;
    _open(channel.session);
  }

  /// Call when the app comes back to the foreground or the phone wakes up.
  ///
  /// The TV has usually dropped a connection that was quiet while the app
  /// slept, so one quiet for longer than [heartbeatTimeout] / 2 is replaced
  /// at once, and a pending reconnect is tried now. Wall-clock time is used
  /// here: the monotonic clock may not advance while the phone sleeps.
  void resume() {
    switch (_snap.status) {
      case ClientStatus.connected:
        if (!_connection.replaceQuietChannel(_wallClock())) return;
        _scheduleRetry(detail: 'App resumed', delay: Duration.zero);
      case ClientStatus.reconnecting:
        _log('App resumed, trying to reconnect now');
        retryNow();
      default:
    }
  }

  /// Closes the connection and stops retrying.
  void disconnect() {
    if (_snap.status != ClientStatus.idle) _log('Disconnecting');
    _channel?.startSession();
    _teardown();
    _everPaired = false;
    _set(const ClientSnapshot(status: ClientStatus.idle));
  }

  Future<void> dispose() async {
    disconnect();
    await _changes.close();
    await _controls.close();
  }

  /// This phone's clock in ms: the clock the frames' `arrivedAtMs` is taken on
  /// (m12 §4), which the viewer measures the playout delay with.
  int get nowMs => _clock.elapsedMilliseconds;

  /// Starts an attempt to reach the host again for [session].
  void _open(int session) {
    final messages = ClientMessages(_host, rtt: _rtt, controls: _controls, input: _input, metrics: _metrics);
    unawaited(_connection.open(session, messages));
  }

  void _scheduleRetry({String? detail, int? osErrorCode, Duration? delay}) {
    final attempt = _snap.attempt + 1;
    delay ??= retryDelays[min(attempt - 1, retryDelays.length - 1)];
    _set(_snap.reconnecting(detail: detail, attempt: attempt, osErrorCode: osErrorCode));
    _log('Reconnecting in ${delay.inMilliseconds} ms (attempt $attempt)');
    final session = _connection.session;
    _retry?.cancel();
    _retry = Timer(delay, () {
      final channel = _connection;
      if (session == channel.session && !channel.hasChannel && !channel.isOpening) _open(session);
    });
  }

  void _giveUp(ClientProblem problem, String? detail, {int? closeCode}) {
    _retry?.cancel();
    _channel?.dropChannel(closeCode: closeCode);
    _everPaired = false;
    _set(_snap.failed(problem, detail));
  }

  void _teardown() {
    _retry?.cancel();
    _retry = null;
    _pendingCode = null;
    _channel?.dropChannel();
  }

  /// Every message goes out here, so the inputs a viewer measures can't miss
  /// the hook: the state a phone sends as it pairs takes this path too.
  void _send(Message message) {
    if (message is InputStateMessage) _viewer?.inputSent(message);
    _channel?.send(message);
  }

  void _set(ClientSnapshot next) {
    final wasConnected = _snap.isConnected;
    _snap = next;
    if (wasConnected && !next.isConnected) _controls.reset();
    if (!_changes.isClosed) _changes.add(next);
  }
}
