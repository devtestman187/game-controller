import 'dart:async';
import 'dart:math';

import 'package:connection/connection.dart';
import 'package:protocol/protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'advertiser.dart';
import 'host_advertising.dart';
import 'host_device_monitor.dart';
import 'host_directories.dart';
import 'host_id.dart';
import 'host_identity.dart';
import 'host_log_export.dart';
import 'host_view_state.dart';
import 'lan_listener.dart';
import 'live_stats.dart';
import 'network_addresses.dart';
import 'saved_pairings.dart';
import 'session_uploader.dart';
import 'simulated_controllers.dart';
import 'stats_service.dart';

/// What the host screens need from the host: the server, its advertising, the
/// game host and the stats (PRD v2 M12, design B1).
///
/// It was `HostController` in the TV app up to M11; the rename makes room for
/// the phone's own host mode. A fake implements it in tests.
abstract class HostService {
  /// Everything the host screens show.
  HostViewState get state;

  /// Fires whenever [state] changes.
  Stream<HostViewState> get changes;

  /// Makes a new pairing code, so phones need the code again (PRD T5).
  void newPairingCode();

  /// How many simulated controllers can run at once.
  static const maxSims = 3;

  /// Adds a simulated controller (up to [maxSims]): it pairs on its own and
  /// presses every button in a loop (M11).
  void addSimulatedController();

  /// Stops every simulated controller.
  void stopSimulatedControllers();

  /// Drops every controller, so each must enter the pairing code again.
  void dropAllConnections();

  /// Forgets paired phones that aren't connected, so they need the code
  /// again. Returns how many were forgotten.
  int forgetPairings();

  /// Saves the log (with a latency summary on top) to a file and returns its
  /// path (PRD T8).
  Future<String> exportLog();

  /// What every game and test screen uses (PRD v2 P3): players, their
  /// gamepads, haptics, latency and analytics records.
  GameHost get gameHost;

  /// Whether the phones that join show the game themselves (m12-joined-view §0.1). False
  /// when this host's own screen is the one everyone watches; the phone host
  /// sets it for the game on the phone. A change applies from the next view a
  /// game starts.
  bool get shareView;
  set shareView(bool value);

  /// Analytics collection, the session files, consent and upload (M9).
  StatsService get stats;

  /// Sounds the games ask for by name (PRD v2 S5), for the sound player.
  Stream<String> get gameSounds;

  /// Every away player's slot ending, with the reason (m12 bug 1108g): the
  /// host's log says whether the phone came back, its grace ran out, or the
  /// round went on without it.
  Stream<AwayEnded> get awayEnded;

  /// After the app was in the background (m12 §2.10): restarts the server on
  /// its port if it stopped listening, and the advertising. Does nothing
  /// when both run.
  Future<void> resume();

  /// Stops everything and releases the port.
  Future<void> dispose();
}

/// Runs the server, advertises it, records the stats and drives the built-in
/// simulated controllers.
///
/// Everything platform-specific comes from the shell through the constructor
/// (S-a, S-b, S-g, M12 design §2.6): the identity, the folders, the
/// advertiser and the stats uploader. Nothing here reads `Platform`, the
/// audio package or a build constant.
class LiveHostService implements HostService {
  /// [identity] names the host and versions its summaries, [directories]
  /// supplies the session and export folders, [advertiser] finds the host on
  /// the network, and [uploader] sends finished sessions (null when the
  /// build knows no cloud store). [inProcess] is the link to the host
  /// device's own player, which only the phone app passes (m12 §1).
  /// [shareView] is false by default: this host's own screen shows the game
  /// unless the shell says the phones do (m12-joined-view §0.1).
  /// [monitor] reads the device's battery and heat (m12 §0.8); without one
  /// the summary records neither. [heartbeatTimeout] is how long the server
  /// waits in silence before it drops a phone; null keeps the server's own
  /// default (packages/connection/lib/src/host_server.dart:33, 4 s), which is
  /// what the apps use. Only a test passes one.
  LiveHostService({
    required SharedPreferences prefs,
    required LogBuffer log,
    required HostIdentity identity,
    required HostDirectories directories,
    required Advertiser advertiser,
    InProcessListener? inProcess,
    SessionUploader? uploader,
    HostDeviceMonitor? monitor,
    bool shareView = false,
    Duration? heartbeatTimeout,
  }) : _log = log.sink('host'),
       _logBuffer = log,
       _identity = identity,
       _directories = directories {
    _advertiser = advertiser;
    // A pending retry stops with this service (the run's review): a host
    // restarted next to it never has the stopped session's id written last.
    final id = loadOrMakeHostId(prefs, Random.secure(), isAlive: () => !_disposed, log: _log);
    _hostId = id;
    final saved = loadPairings(prefs);
    _server = HostServer(
      // The same 4 s as the server's default (host_server.dart:33), spelled out
      // because a named argument cannot be left out on a null.
      heartbeatTimeout: heartbeatTimeout ?? const Duration(seconds: 4),
      hostId: id,
      hostName: identity.defaultHostName,
      appVersion: identity.appVersion,
      // Phones reach this host on the LAN, and a phone its own player here (D1).
      listeners: [
        LanListener(hostName: identity.defaultHostName, log: log.sink('host')),
        ?inProcess,
      ],
      // Saved, so phones reconnect without a code after the app restarts.
      pairings: saved,
      onPairingsChanged: (p) => savePairings(prefs, p),
      log: log.sink('host'),
      // Touch metrics and the rating prompt (M9), and each player's character
      // in the players message and the frames (M16 identity): a phone asks for
      // another character only of a host that lists it.
      capabilities: const [Capability.metrics, Capability.rating, Capability.identity, Capability.choices],
    );
    _gameHost = ServerGameHost(_server)..shareView = shareView;
    _stats = LiveStats(
      server: _server,
      host: _gameHost,
      prefs: prefs,
      exportDirectory: directories.exports,
      hostType: identity.hostType,
      hostApp: identity.appWithBuild,
      hostOs: identity.hostOs,
      log: log.sink('stats'),
      uploader: uploader,
      monitor: monitor,
    );
    _sims = SimulatedControllers(
      hostId: id,
      appVersion: identity.appVersion,
      log: _log,
      logBuffer: log,
      changed: _emit,
    );
    if (saved.isNotEmpty) {
      _log('Remembered ${saved.length} paired controller${saved.length == 1 ? '' : 's'}');
    }
    _serverSub = _server.changes.listen((_) => _emit());
    _advertiserSub = _advertiser.changes.listen((_) => _emit());
  }

  /// How often the host re-reads the machine's addresses while it runs: a
  /// Wi-Fi reconnect changes them, and the home screen shows the latest ones
  /// (PRD T5).
  static const addressRefreshInterval = Duration(seconds: 10);

  final LogSink _log;
  final LogBuffer _logBuffer;
  final HostIdentity _identity;
  final HostDirectories _directories;
  late final Advertiser _advertiser;
  late final String _hostId;
  late final HostServer _server;
  late final ServerGameHost _gameHost;
  late final LiveStats _stats;
  late final SimulatedControllers _sims;
  late final StreamSubscription<HostSnapshot> _serverSub;
  late final StreamSubscription<AdvertiserStatus> _advertiserSub;
  final _changes = StreamController<HostViewState>.broadcast();

  List<LocalAddress> _addresses = const [];
  String? _serverError;
  Timer? _addressTimer;
  bool _disposed = false;

  /// The advertiser's status is read here rather than copied, so it is always
  /// the latest one.
  @override
  HostViewState get state {
    final advert = _advertiser.status;
    return HostViewState(
      hostName: _identity.defaultHostName,
      host: _server.snapshot,
      addresses: _addresses,
      advertise: advert.state,
      advertisedName: advert.advertisedName,
      advertiseError: advert.error,
      serverError: _serverError,
      sims: _sims.snapshots,
    );
  }

  @override
  Stream<HostViewState> get changes => _changes.stream;

  /// Starts the stats, the server and advertising, and keeps the addresses
  /// fresh while it runs.
  Future<void> start() async {
    _log(
      '${_identity.serviceName} ${_identity.versionLabel} on ${_identity.hostOs}, host ID ${_hostId.substring(0, 6)}',
    );
    // Stats first, so the first phone already counts.
    try {
      await _stats.start(await _directories.sessions());
    } catch (e) {
      _log('Stats are off: $e');
    }
    try {
      await _server.start();
    } catch (e) {
      _serverError = 'The server could not start: $e';
      _log(_serverError!);
      _emit();
      return;
    }
    await _refreshAddresses();
    // Addresses change when Wi-Fi reconnects, so keep them fresh.
    _addressTimer = Timer.periodic(addressRefreshInterval, (_) => _refreshAddresses());
    await _startAdvertising();
  }

  @override
  Future<void> resume() async {
    if (_disposed) return;
    if (!_server.snapshot.running) {
      try {
        await _server.start();
      } catch (e) {
        _serverError = 'The server could not start: $e';
        _log(_serverError!);
        _emit();
        return;
      }
      _serverError = null;
      await _refreshAddresses();
      _addressTimer ??= Timer.periodic(addressRefreshInterval, (_) => _refreshAddresses());
      _emit();
    }
    if (_advertiser.status.state != AdvertiseState.advertising) await _startAdvertising();
  }

  @override
  void newPairingCode() => _server.newPairingCode();

  @override
  void dropAllConnections() => _server.dropAllConnections();

  @override
  int forgetPairings() => _server.forgetDisconnected();

  @override
  Future<String> exportLog() async {
    final dir = await _directories.exports();
    final path = await writeLogExport(
      dir: dir,
      state: state,
      log: _logBuffer,
      identity: _identity,
      now: DateTime.now(),
    );
    _log('Log saved to $path');
    return path;
  }

  @override
  GameHost get gameHost => _gameHost;

  @override
  bool get shareView => _gameHost.shareView;

  @override
  set shareView(bool value) => _gameHost.shareView = value;

  @override
  StatsService get stats => _stats;

  @override
  Stream<String> get gameSounds => _gameHost.sounds;

  @override
  Stream<AwayEnded> get awayEnded => _gameHost.awayEnded;

  @override
  void addSimulatedController() {
    final port = _server.port;
    if (port == null || _sims.snapshots.length >= HostService.maxSims) return;
    _sims.add(port: port, pairingCode: _server.pairingCode);
    _emit();
  }

  @override
  void stopSimulatedControllers() {
    if (_sims.snapshots.isEmpty) return;
    _sims.stopAll();
    _emit();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _addressTimer?.cancel();
    await _sims.dispose();
    await _advertiserSub.cancel();
    await _advertiser.stop();
    await _stats.dispose();
    await _gameHost.dispose();
    await _serverSub.cancel();
    await _server.dispose();
    await _changes.close();
  }

  Future<void> _startAdvertising() =>
      startAdvertising(advertiser: _advertiser, identity: _identity, hostId: _hostId, port: _server.port);

  Future<void> _refreshAddresses() async {
    try {
      final scan = await networkAddresses();
      if (!sameAddresses(scan.shown, _addresses)) {
        _addresses = scan.shown;
        _log(_addressesLine(scan));
        _emit();
      }
    } catch (e) {
      _log('Could not list network addresses: $e');
    }
  }

  void _emit() {
    if (!_disposed && !_changes.isClosed) _changes.add(state);
  }
}

/// "Addresses: 192.168.50.193 (en0), 192.168.0.2 (en2); dropped 10.1.2.3
/// (pdp_ip0)": every interface the OS gave, with its address, and what became
/// of it, so the next report's log names the interface the phone actually
/// has (bug 1107b). The `Addresses:` prefix stays: it is how the log marks
/// the line.
String _addressesLine(AddressScan scan) {
  String list(List<LocalAddress> addresses) => addresses.map((a) => '${a.address} (${a.interfaceName})').join(', ');
  final shown = scan.shown.isEmpty ? 'none' : list(scan.shown);
  return scan.dropped.isEmpty ? 'Addresses: $shown' : 'Addresses: $shown; dropped ${list(scan.dropped)}';
}
