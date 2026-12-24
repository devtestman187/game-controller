import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:protocol/protocol.dart';
import 'package:test_game/test_game.dart' show ArenaMapLibrary;

import '../support/fake_prefs.dart';
import '../support/host_harness.dart' show testMaps;
import '../support/night_harness.dart';

/// The seed of the night's random source in the system tests.
const systestSeed = 1;

/// The game host's players as the host reports them: the real roster, with no host service behind it.
final class _HostRoster extends GamePlayersNotifier {
  _HostRoster(this._host);

  final ServerGameHost _host;

  @override
  List<GamePlayer> build() {
    final sub = _host.playersChanged.listen((p) => state = p);
    ref.onDispose(sub.cancel);
    return _host.players;
  }
}

/// A real, paired phone: a [ControllerClient] that records the vote rounds it is offered.
final class SystestPhone {
  SystestPhone._(this.id, this.client);

  /// The controller (and player) id.
  final String id;

  /// The phone's connection to the host.
  final ControllerClient client;

  /// Every choice round the phone was offered, oldest first.
  final offers = <ChoicesMessage>[];

  /// Every opening and city message the phone was sent, and every choice round, in the order they arrived.
  final arrivals = <Message>[];

  /// The opening messages the phone was sent, oldest first (only a phone that listed [Capability.opening] gets them).
  List<OpeningMessage> get openings => arrivals.whereType<OpeningMessage>().toList();

  /// The city messages the phone was sent, oldest first (only a phone that listed [Capability.city] gets them).
  List<CityStateMessage> get cities => arrivals.whereType<CityStateMessage>().toList();

  /// Votes for the [index]th offered card of the latest round, as a tap on that card does.
  void vote(int index, {bool locked = true}) {
    final offer = offers.last;
    if (index < 0 || index >= offer.cards.length) {
      fail('no card $index in the latest offer; the phone was offered ${_offered()}');
    }
    client.sendChoicePick(ChoicePickMessage(round: offer.round, pick: offer.cards[index].id, locked: locked));
  }

  /// Votes for card [cardId] of [offer], the offer a wait matched, whatever the phone was offered since. Fails, naming
  /// every offer the phone holds, when [offer] lacks the card.
  void voteCard(ChoicesMessage offer, String cardId, {bool locked = true}) {
    if (!offer.cards.any((c) => c.id == cardId)) {
      fail('card $cardId is not in the offer voted on (round ${offer.round}); the phone was offered ${_offered()}');
    }
    client.sendChoicePick(ChoicePickMessage(round: offer.round, pick: cardId, locked: locked));
  }

  /// Every offer the phone holds, oldest first, as `round N: card ids`.
  String _offered() => [for (final o in offers) 'round ${o.round}: ${o.cards.map((c) => c.id).join(', ')}'].join('; ');
}

/// A phone of an old build that lists no [Capability.choices]: raw frames, as the connection tests' WirePhone.
final class SystestOldPhone {
  SystestOldPhone._(this.id, this._channel) {
    _channel.incoming.listen((data) {
      final message = _codec.decode(data);
      if (message != null) fromHost.add(message);
    });
  }

  static const _codec = MessageCodec();

  /// The controller (and player) id.
  final String id;
  final MessageChannel _channel;

  /// Every message the host sent this phone, oldest first.
  final fromHost = <Message>[];
  int _seq = 0;

  void _send(Message message) => _channel.send(_codec.encode(message));

  /// Presses each of [buttons], then lets go.
  void press(Set<ControllerButton> buttons) {
    _send(InputStateMessage(seq: ++_seq, buttons: buttons));
    _send(InputStateMessage(seq: ++_seq));
  }

  /// The labels of the latest game layout the host sent, or null when it sent none.
  Map<ControllerButton, String>? get latestLabels => fromHost.whereType<GameLayoutMessage>().lastOrNull?.labels;
}

/// A host with real phones on a real [HostServer], and a night over them: see [openSystest].
final class Systest {
  Systest._(this.tester, this.server, this.host, this.container, this.listener, this.address);

  final WidgetTester tester;
  final HostServer server;
  final ServerGameHost host;
  final ProviderContainer container;
  final ChannelListener listener;
  final HostAddress address;
  final phones = <SystestPhone>[];
  final oldPhones = <SystestOldPhone>[];
  final _subs = <StreamSubscription<Message>>[];
  bool _closed = false;

  /// Null by default, so every systest settles as always. A device night sets it to "another activity is in front".
  bool Function()? pauseWhile;

  /// The real time one paused settle waits, and how long the hook may hold in a row (counted in those slices, across
  /// settles) before the night fails. A test of the cap shortens both.
  Duration pauseSlice = const Duration(milliseconds: 100);
  Duration pauseCap = const Duration(seconds: 120);
  Duration _pausedFor = Duration.zero;

  /// How settle moves the clock and draws a frame. A device night's pump waits for a real frame; a test of the pause
  /// swaps in one that does not return until "Flutter is back in front".
  late Future<void> Function(Duration) pumpFrame = (time) => tester.pump(time);

  /// Lets go of everything the host holds, so no timer is left running (a widget test fails on one).
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    // The tree goes first: a mounted widget that reads a provider on a frame would otherwise read a disposed container.
    try {
      // A device night can end with a pump still waiting for its frame, even with Godot still in front; the pump below
      // may not start before it returns. [pauseCap] bounds the wait.
      while (!await _awaitPending()) {
        await _pauseOnce();
      }
      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      // Even if the pump throws, the container must still be disposed and the subscriptions cancelled.
      container.dispose();
      await tester.runAsync(() async {
        for (final sub in _subs) {
          await sub.cancel();
        }
      });
    }
    await tester.runAsync(() async {
      for (final phone in phones) {
        await phone.client.dispose();
      }
      await host.dispose();
      await server.dispose();
    });
    await tester.pump(const Duration(seconds: 1));
  }

  /// Lets what is in flight arrive: the in-process link needs only the clock to move. A socket frame needs the real
  /// event loop and the test's fake zone in turn (a write is queued in the fake zone and runs only on a pump), so
  /// a socket link alternates [_socketRounds] times between a real wait of up to [_socketWait] (left early once
  /// [done] holds) and a zero pump, and stops early when [done] holds. The last step moves the clock by [time].
  ///
  /// While [pauseWhile] returns true (a device night with another activity in front of Flutter, which gets no frames),
  /// it waits one real [pauseSlice] and returns without any pump; once it returns false it pumps as above.
  Future<void> settle({Duration time = _settleStep, bool Function()? done}) async {
    final paused = pauseWhile;
    if (paused != null && paused()) return _pauseOnce();
    _pausedFor = Duration.zero;
    // A pump left pending when Godot came to the front must return before any new one starts: no two overlap.
    if (!await _awaitPending()) return _pauseOnce();
    if (listener is! InProcessListener) {
      for (var round = 0; round < _socketRounds; round++) {
        await tester.runAsync(() => _waitForSocket(done));
        if (!await _pump(Duration.zero)) return _pauseOnce();
        if (done != null && done()) break;
      }
    }
    if (!await _pump(time)) return _pauseOnce();
  }

  /// Never blocks: the night's own work (the fired schedule, the votes) runs between settles, and it is what ends the
  /// pause. One real slice gives sockets and real timers their time; no pump, so no frame is waited for.
  Future<void> _pauseOnce() async {
    _pausedFor += pauseSlice;
    if (_pausedFor > pauseCap) {
      fail('Godot stayed in front $pauseCap (godotInFront never fell); Flutter got no frames');
    }
    await tester.runAsync(() => Future<void>.delayed(pauseSlice));
  }

  /// The pump still waiting for a frame, when Godot came to the front while it ran. Only a night with [pauseWhile] set
  /// tracks it; every other test awaits its pumps directly.
  Future<void>? _pending;

  /// Pumps once. With [pauseWhile] set, a pump that has not returned when Godot is in front is left pending (the
  /// activity stopped before the frame was drawn) and this returns false. True when the pump returned.
  Future<bool> _pump(Duration time) {
    final paused = pauseWhile;
    if (paused == null) return pumpFrame(time).then((_) => true);
    final pending = _pending = pumpFrame(time)..ignore();
    return _race(pending, paused);
  }

  /// False while a stuck pump is still pending and Godot is in front; true when none is pending or it returned.
  Future<bool> _awaitPending() async {
    final pending = _pending;
    final paused = pauseWhile;
    if (pending == null || paused == null) return true;
    return _race(pending, paused);
  }

  /// Waits (in real time) for [pump] to return, or for [paused] to turn true. A pump that returns while Godot is not
  /// in front for [pauseCap] never will: that fails the night rather than hanging it.
  Future<bool> _race(Future<void> pump, bool Function() paused) async {
    var returned = false;
    Object? error;
    StackTrace? stack;
    unawaited(
      pump.then<void>(
        (_) => returned = true,
        onError: (Object e, StackTrace s) {
          error = e;
          stack = s;
          returned = true;
        },
      ),
    );
    final waited = Stopwatch()..start();
    await tester.runAsync(() async {
      while (!returned && !paused()) {
        if (waited.elapsed > pauseCap) fail('a pump did not return in $pauseCap while Flutter was in front');
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
    });
    if (!returned) return false;
    _pending = null;
    final e = error;
    if (e != null) Error.throwWithStackTrace(e, stack!);
    return true;
  }

  /// How many times a socket settle alternates between the real event loop and the fake zone. Measured: with
  /// three, a vote test lost a phone's vote (1 of 2 counted); five passed twice. The cause of the extra rounds is
  /// not found (f1-report.md); a scratch test with three phones and no other traffic needed three.
  static const _socketRounds = 5;

  /// The clock step of one settle, used by [settle] by default and by [until] each time round.
  static const _settleStep = Duration(milliseconds: 50);

  /// The real time a socket reply needs. Without [done] it is waited in one go, as before the poll existed. With
  /// [done] it is polled in [_socketPollSlice] steps and ends as soon as [done] holds; it never waits more than
  /// [_socketWait] in total.
  static const _socketWait = Duration(milliseconds: 40);
  static const _socketPollSlice = Duration(milliseconds: 10);

  static Future<void> _waitForSocket(bool Function()? done) async {
    if (done == null) {
      await Future<void>.delayed(_socketWait);
      return;
    }
    final clock = Stopwatch()..start();
    while (clock.elapsed < _socketWait) {
      if (done()) return;
      final left = _socketWait - clock.elapsed;
      await Future<void>.delayed(left < _socketPollSlice ? left : _socketPollSlice);
    }
  }

  /// Moves the clock on by [total] in steps of [step], letting everything in flight arrive in between.
  Future<void> elapse(Duration total, {Duration step = const Duration(milliseconds: 500)}) async {
    for (var left = total; left > Duration.zero; left -= step) {
      await settle(time: left < step ? left : step);
    }
  }

  /// What each side holds now: the host's players, and every phone's link and latest offer. For a failing wait.
  String describe() {
    final players = [for (final p in host.players) '${p.id}${p.away ? ' (away)' : ''}'];
    final links = [
      for (final p in phones)
        '${p.id} ${p.client.snapshot.isConnected ? 'connected' : 'not connected'}, '
            '${p.offers.length} offers, last round ${p.offers.lastOrNull?.round}',
    ];
    return 'host players: ${players.join(', ')}; phones: ${links.join('; ')}';
  }

  /// Settles until [done] holds, or fails after about [limit] of the clock. The failure says [describe] and [why].
  Future<void> until(
    bool Function() done, {
    Duration limit = const Duration(seconds: 10),
    String Function()? why,
  }) async {
    var spent = Duration.zero;
    while (!done()) {
      if (spent > limit) {
        fail('the state was not reached in $limit${why == null ? '' : ' (${why()})'}. ${describe()}');
      }
      await settle(done: done);
      // A paused settle moves no clock: the pause has its own cap.
      if (_pausedFor == Duration.zero) spent += _settleStep;
    }
  }

  /// Waits until [phone]'s latest offer is of [round] and holds card [cardId], then votes for that card on the offer
  /// the wait matched, not on whatever the phone holds last by then. [afterMatch] runs between the wait and the vote
  /// (a test seam: it lets a test land a later offer at that instant).
  Future<void> voteWhenOffered(
    SystestPhone phone,
    int round,
    String cardId, {
    bool locked = true,
    void Function()? afterMatch,
  }) async {
    ChoicesMessage? matched;
    await until(() {
      final offer = phone.offers.lastOrNull;
      final isMatch = offer != null && offer.round == round && offer.cards.any((c) => c.id == cardId);
      if (isMatch) matched = offer;
      return isMatch;
    });
    afterMatch?.call();
    phone.voteCard(matched!, cardId, locked: locked);
  }

  /// Adds a phone with the vote capability that connects and pairs; it returns once the host lists it. With [reuse]
  /// the phone is the [id]'s earlier one coming back. A phone of the new build lists [capabilities] with `opening` and
  /// `city` too.
  Future<SystestPhone> addPhone(String id, {List<String> capabilities = const [Capability.choices]}) async {
    final client = ControllerClient(
      identity: ControllerIdentity(
        controllerId: id,
        name: 'Phone $id',
        platform: 'android',
        appVersion: 'test',
        capabilities: capabilities,
      ),
      connector: listener is InProcessListener
          ? InProcessConnector(listener as InProcessListener)
          : WebSocketConnector(connectTimeout: const Duration(seconds: 1)),
      heartbeatInterval: const Duration(milliseconds: 100),
      // The heartbeat clocks of host and phone are real Stopwatches while their timers run on the test's fake clock, so a
      // slow synchronous pump (a cold build on a loaded machine) reads as seconds of silence and drops the phone, which
      // never retries (retryDelays). Only a hung test can reach this long a timeout.
      heartbeatTimeout: const Duration(minutes: 5),
      retryDelays: const [Duration(minutes: 30)],
    );
    final phone = SystestPhone._(id, client);
    _subs.addAll([
      client.choices.listen((m) {
        phone.offers.add(m);
        phone.arrivals.add(m);
      }),
      client.openings.listen(phone.arrivals.add),
      client.cities.listen(phone.arrivals.add),
    ]);
    client.connect(address, code: server.pairingCode);
    await until(() => client.snapshot.isConnected && host.players.any((p) => p.id == id && !p.away));
    phones.add(phone);
    return phone;
  }

  /// Brings a phone that dropped back: the same client connects again.
  Future<void> rejoin(SystestPhone phone) async {
    phone.client.connect(address, code: server.pairingCode);
    await until(() => phone.client.snapshot.isConnected && host.players.any((p) => p.id == phone.id && !p.away));
  }

  /// Adds an old phone (no vote capability) that pairs on the in-process link.
  Future<SystestOldPhone> addOldPhone(String id) async {
    final link = listener as InProcessListener;
    final phone = SystestOldPhone._(id, link.connect());
    // An old build lists the layout and status it can show, and not the choices.
    phone._send(
      HelloMessage(
        controllerId: id,
        name: 'Old $id',
        platform: 'android',
        appVersion: 'test',
        capabilities: const [Capability.layout, Capability.status],
      ),
    );
    await until(() => phone.fromHost.any((m) => m is WelcomeMessage));
    phone._send(PairRequestMessage(code: server.pairingCode));
    await until(() => host.players.any((p) => p.id == id));
    oldPhones.add(phone);
    return phone;
  }

  /// The player ids the host lists now, in number order.
  List<String> get playerIds => [for (final p in host.players) p.id];

  /// Plays one round for the night: [points] by player id, the first of them the winner.
  void recordRound(Map<String, int> points) {
    container.read(partyNightProvider.notifier).recordRound(roundResult(points: points, winners: {points.keys.first}));
  }
}

/// A host on the in-process link (or, with [webSocket], on localhost) with a night's providers over it, prefs
/// [prefs] and the picker [picker]. Every timer runs on the test's fake clock. [overrides] come after the system
/// test's own, for a test that mounts a screen or fires the night's schedule by hand. [maps] replace the repo's map
/// data files (a device run has no repo tree).
Future<Systest> openSystest(
  WidgetTester tester, {
  NightPicker picker = NightPicker.vote,
  FakePrefs? prefs,
  bool webSocket = false,
  ArenaMapLibrary? maps,
  List<Override> overrides = const [],
}) async {
  // The test binding answers every HTTP request itself; the phones need the real socket.
  if (webSocket) HttpOverrides.global = null;
  final ChannelListener listener = webSocket
      ? WebSocketListener(preferredPort: 0, hostName: 'Test TV')
      : InProcessListener();
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [listener],
    heartbeatInterval: const Duration(milliseconds: 100),
    // The heartbeat clocks of host and phone are real Stopwatches while their timers run on the test's fake clock, so a
    // slow synchronous pump (a cold build on a loaded machine) reads as seconds of silence and drops the phone, which
    // never retries (retryDelays). Only a hung test can reach this long a timeout.
    heartbeatTimeout: const Duration(minutes: 5),
    capabilities: const [Capability.choices],
  );
  // The host's heartbeat timer belongs to the zone that starts it. Started under runAsync it beat in real time beside
  // the in-process link on the fake clock, and a wait that only pumps could then never get the frames: the phones were
  // connected and no vote offer reached them. Only a socket needs the real event loop to start.
  if (webSocket) {
    await tester.runAsync(server.start);
  } else {
    final started = server.start();
    await tester.pump(); // Runs the start's steps, which wait in the fake zone for a flush.
    await started;
  }
  final host = ServerGameHost(server);
  final container = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(prefs ?? FakePrefs()),
      gameHostProvider.overrideWithValue(host),
      gamePlayersProvider.overrideWith(() => _HostRoster(host)),
      arenaMapLibraryProvider.overrideWith((ref) => maps ?? testMaps()),
      nightRandomProvider.overrideWithValue(Random(systestSeed)),
      ...overrides,
    ],
  );
  container.read(nightSettingsProvider.notifier).update(NightSettings(picker: picker));
  final address = webSocket
      ? HostAddress(addresses: ['127.0.0.1'], port: server.port!)
      : HostAddress.local(hostId: server.hostId, name: server.hostName);
  final systest = Systest._(tester, server, host, container, listener, address);
  _open.add(systest);
  return systest;
}

final _open = <Systest>[];

/// A widget test whose hosts are closed at its end, however it ends.
/// A [skip] that is a reason string or true skips the test (testWidgets takes only a bool, so the reason is for the
/// reader of the call).
void systestWidgets(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  Object? skip,
  Timeout? timeout,
}) {
  testWidgets(
    description,
    (tester) async {
      try {
        await body(tester);
      } finally {
        for (final systest in _open) {
          await systest.close();
        }
        _open.clear();
      }
    },
    skip: skip != null && skip != false,
    timeout: timeout,
  );
}

/// Prefs that keep every string in a JSON file under [directory], so a second instance on the same directory reads
/// what the first saved, as a host that restarts does.
final class DiskPrefs extends FakePrefs {
  /// Opens the prefs file in [directory], loading what an earlier instance saved there.
  DiskPrefs(this.directory) {
    if (file.existsSync()) {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      saved.addAll({for (final e in json.entries) e.key: e.value! as String});
    }
  }

  /// The real directory the file lives in.
  final Directory directory;

  /// The prefs file.
  File get file => File('${directory.path}${Platform.pathSeparator}prefs.json');

  void _flush() => file.writeAsStringSync(jsonEncode(saved));

  @override
  Future<bool> setString(String key, String value) {
    final ok = super.setString(key, value);
    _flush();
    return ok;
  }

  @override
  Future<bool> remove(String key) {
    final ok = super.remove(key);
    _flush();
    return ok;
  }
}
