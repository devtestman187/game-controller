// The Godot map home on the host phone (M17 godot-phone, slice C2). The feed's transport is covered by party_host's
// systest; here a fake map home stands in for it and the rest is the phone's real wiring: its own client, its host,
// the night's vote and the lifecycle.
// ignore_for_file: implementation_imports
import 'dart:io';

import 'package:controller/src/host/host_overrides.dart';
import 'package:controller/src/host/host_start_sheet.dart';
import 'package:controller/src/host/hosting.dart';
import 'package:controller/src/host/phone_godot.dart';
import 'package:controller/src/host/phone_host.dart';
import 'package:controller/src/providers.dart' show gameShownProvider;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderContainer;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';

import 'support/godot_fakes.dart';
import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

typedef _FakeHome = FakeGodotHome;

void main() {
  setUpAll(loadPuzzles);
  setUpAll(loadHostFonts);
  setUpAll(loadIconFont);

  /// Hosts on this phone and plays round 1 of a City Rush night picked by [picker]; the night's scoreboard follows, where
  /// a vote picker opens the vote for round 2. [roundsPlayed] more rounds are in the night's books first.
  Future<PhoneHost> hostAtScoreboard(
    WidgetTester tester, {
    NightPicker picker = NightPicker.vote,
    HostChoice choice = HostChoice.onPhone,
    int roundsPlayed = 1,
    party.NightLength length = party.NightLength.five,
  }) async {
    final host = await enterHostMode(tester, choice: choice, gameList: false);
    final container = hostContainer(tester);
    container
        .read(nightSettingsProvider.notifier)
        .update(NightSettings(length: length, cityRush: true, picker: picker));
    final night = container.read(party.partyNightProvider.notifier)
      ..start(
        length: length,
        awards: const [party.NightAward.bestHelper, party.NightAward.comeback, party.NightAward.sharpshooter],
      );
    final flow = container.read(nightFlowControllerProvider)!;
    flow.startNow();
    final me = container.read(party.gamePlayersProvider).where((p) => p.ownPlayer || p.local).map((p) => p.id);
    final who = me.isEmpty ? 'solo' : me.first;
    for (var i = 0; i < roundsPlayed; i++) {
      night.recordRound(RoundResult(game: 'puzzle', winners: {who}, points: {who: 1}));
    }
    // The round ends, and the scoreboard is the next beat (hostAtStop's second `next` is the stop).
    flow
      ..roundEnded()
      ..next();
    await settle(tester);
    return host;
  }

  Future<_FakeHome> pumpWithGodot(WidgetTester tester, {List<Override> extra = const []}) async {
    final home = _FakeHome();
    addTearDown(home.dispose);
    await pumpHostApp(
      tester,
      extra: [
        godotMapHomeProvider.overrideWithValue(home),
        // The vote stays open for the whole test: the test's clock runs ahead of the real one while it waits.
        nightVoteDurationProvider.overrideWithValue(const Duration(minutes: 5)),
        ...extra,
      ],
    );
    return home;
  }

  Future<void> finish(WidgetTester tester, PhoneHost host) async {
    hostContainer(tester).read(party.partyNightProvider.notifier).end();
    await settle(tester);
    await tester.runAsync(host.dispose);
  }

  Future<void> openVote(WidgetTester tester, _FakeHome home) async {
    final container = hostContainer(tester);
    await until(tester, () => container.read(nightVoteProvider)?.isOpen ?? false, () => 'The vote did not open');
    await until(
      tester,
      () => home.sent.isNotEmpty && home.sent.last.voteHere == true,
      () =>
          'No voteHere was sent: sent ${home.sent}, vote ${container.read(nightVoteProvider)?.isOpen}, '
          'stage ${container.read(nightFlowControllerProvider)?.flow.stage}, '
          'city ${container.read(cityNightProvider) != null}, front ${home.front}, '
          'taps ${container.read(godotTapsProvider)?.canVote()}/${container.read(godotTapsProvider)?.playsHere()}',
    );
  }

  group('a normal build', () {
    testWidgets('has no Godot: no map home, none in front, the 2D map home shows, and the surface answers quietly', (
      tester,
    ) async {
      await pumpHostApp(tester);
      final host = await hostAtScoreboard(tester);
      final container = hostContainer(tester);
      expect(godotHostEnabled, isFalse);
      expect(container.read(godotMapHomeProvider), isNull);
      expect(container.read(party.hostGodotInFrontProvider)(), isFalse);
      expect(find.byKey(const Key('mapShopRail')), findsOneWidget, reason: 'the 2D map home');
      // No handler on the platform channel: the call comes back without an error.
      await tester.runAsync(() => ChannelGodotSurface().launch(1, 'token'));
      await tester.runAsync(() => ChannelGodotSurface().front());
      await finish(tester, host);
    });
  });

  group('keep-running on iOS with no run record', () {
    testWidgets('no map home: the 2D map home shows, Godot is not in front, and the night goes on', (tester) async {
      await pumpHostApp(
        tester,
        extra: [godotHostEnabledProvider.overrideWithValue(true), godotKeepsRunningProvider.overrideWithValue(true)],
      );
      final host = await hostAtScoreboard(tester);
      final container = hostContainer(tester);
      expect(container.read(godotMapHomeProvider), isNull);
      expect(container.read(party.hostGodotInFrontProvider)(), isFalse);
      expect(find.byKey(const Key('mapShopRail')), findsOneWidget, reason: 'the 2D map home');
      expect(container.read(party.partyNightProvider)!.isOver, isFalse, reason: 'round 1 of 5: the night goes on');
      await finish(tester, host);
    });
  });

  group('the touch UI switch', () {
    // The phone passes --touch-ui=1 to Godot with every launch (Android's touch detection is unproven); the TV passes
    // --touch-ui=0, so Godot does not ask Android, which answers "touch" on a TV.
    Future<Map<Object?, Object?>> launchArgs(WidgetTester tester, party.GodotSurface surface) async {
      final calls = <MethodCall>[];
      const channel = MethodChannel('thumbparty/godot_host');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return 'ok';
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
      );
      await tester.runAsync(() => surface.launch(40123, 'abcdef0123456789abcdef0123456789'));
      expect(calls.single.method, 'launch');
      return calls.single.arguments as Map<Object?, Object?>;
    }

    testWidgets('the phone host\'s surface launches Godot with --touch-ui=1', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester, gameList: false);
      final surface = hostContainer(tester).read(godotSurfaceProvider);
      final args = await launchArgs(tester, surface);
      // The whole map: with keep-running off (Android) nothing else goes along, no record folder and no test kind.
      expect(args, {
        'port': 40123,
        'token': 'abcdef0123456789abcdef0123456789',
        'look': ['--touch-ui=1'],
      });
      await tester.runAsync(host.dispose);
    });

    // The iOS crash record (batch A3) lives on this launch: without the folder there is no native log, no engine log and
    // no test problem. It goes through the app's own overrides, as a phone's launch does.
    testWidgets('with keep-running and a run record, the phone\'s launch names the folder and takes the test once', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('godot-phone-record-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final container = ProviderContainer(
        overrides: [
          ...phoneHostOverrides(directories: TempHostDirectories(dir)),
          godotKeepsRunningProvider.overrideWithValue(true),
          godotRunStoreMakerProvider.overrideWithValue(() => party.GodotRunStore(dir: dir, version: '1.0.0')),
        ],
      );
      addTearDown(container.dispose);
      container.read(godotTestProblemProvider.notifier).arm(GodotTestProblem.hang);
      final launch = {
        'port': 40123,
        'token': 'abcdef0123456789abcdef0123456789',
        'look': ['--touch-ui=1', '--keep-running=1'],
        'record': dir.path,
      };
      expect(await launchArgs(tester, container.read(godotSurfaceProvider)), {...launch, 'test': 'hang'});
      expect(await launchArgs(tester, container.read(godotSurfaceProvider)), launch, reason: 'one launch only');
    });

    test('the touch switch comes after the look switches', () {
      expect(phoneGodotLookArgs('night'), ['--lightsper=2', '--headlights=0', '--touch-ui=1']);
      expect(phoneGodotLookArgs(''), ['--touch-ui=1']);
    });

    test('keep-running adds --keep-running=1 after the touch switch, and only when asked', () {
      expect(phoneGodotLookArgs('night', keepRunning: true), [
        '--lightsper=2',
        '--headlights=0',
        '--touch-ui=1',
        '--keep-running=1',
      ]);
      expect(phoneGodotLookArgs('night'), isNot(contains('--keep-running=1')));
    });

    testWidgets('the TV\'s surface (the plain default) launches Godot with --touch-ui=0', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final args = await launchArgs(tester, container.read(godotSurfaceProvider));
      expect(args, {
        'port': 40123,
        'token': 'abcdef0123456789abcdef0123456789',
        'look': ['--touch-ui=0'],
      });
    });
  });

  group('with the Godot map home', () {
    testWidgets('an input vote goes through the phone\'s own client and lands in nightVoteProvider', (tester) async {
      final home = await pumpWithGodot(tester);
      final host = await hostAtScoreboard(tester);
      await openVote(tester, home);
      final container = hostContainer(tester);
      final offered = container.read(nightVoteProvider)!.offered;
      expect(offered.length, greaterThanOrEqualTo(3));
      expect(home.sent.last.voteHere, isTrue);
      expect(home.sent.last.myPick, isNull);
      expect(container.read(nightVoteProvider)!.counts, isEmpty);

      home.input.add(const GodotInput(what: 'vote', index: 2));
      await until(
        tester,
        () => container.read(nightVoteProvider)!.counts[offered[2].id] == 1,
        () => 'The vote did not land: ${container.read(nightVoteProvider)!.counts}',
      );
      expect(container.read(nightVoteProvider)!.counts, {offered[2].id: 1});
      await until(tester, () => home.sent.last.myPick == 2, () => 'myPick was not sent: ${home.sent.last}');

      // Another card moves the vote.
      home.input.add(const GodotInput(what: 'vote', index: 0));
      await until(
        tester,
        () => container.read(nightVoteProvider)!.counts[offered[0].id] == 1,
        () => 'The second vote did not land: ${container.read(nightVoteProvider)!.counts}',
      );
      expect(container.read(nightVoteProvider)!.counts, {offered[0].id: 1});
      await until(tester, () => home.sent.last.myPick == 0, () => 'myPick did not follow: ${home.sent.last}');
      await finish(tester, host);
    });

    testWidgets('a vote index outside the offered cards is ignored', (tester) async {
      final home = await pumpWithGodot(tester);
      final host = await hostAtScoreboard(tester);
      await openVote(tester, home);
      final container = hostContainer(tester);
      home.input.add(const GodotInput(what: 'vote', index: 9));
      home.input.add(const GodotInput(what: 'vote', index: -1));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      expect(container.read(nightVoteProvider)!.counts, isEmpty);
      expect(container.read(phoneVotePickProvider), isNull);
      await finish(tester, host);
    });

    testWidgets('a pick that changes by itself is sent: voteHere and myPick are re-read', (tester) async {
      final home = await pumpWithGodot(tester);
      final host = await hostAtScoreboard(tester);
      await openVote(tester, home);
      final container = hostContainer(tester);
      final round = container.read(nightVoteProvider)!.round;
      final before = home.sent.length;

      container.read(phoneVotePickProvider.notifier).set((round: round, index: 1));
      await tester.pump();
      expect(home.sent.length, before + 1, reason: 'one re-sync');
      expect(home.sent.last.myPick, 1);
      expect(home.sent.last.voteHere, isTrue);
      await finish(tester, host);
    });

    testWidgets('a pick of an earlier vote is not this vote\'s myPick', (tester) async {
      final home = await pumpWithGodot(tester);
      final host = await hostAtScoreboard(tester);
      await openVote(tester, home);
      final container = hostContainer(tester);
      final round = container.read(nightVoteProvider)!.round;
      container.read(phoneVotePickProvider.notifier).set((round: round - 1, index: 1));
      await tester.pump();
      expect(home.sent.last.myPick, isNull);
      await finish(tester, host);
    });

    testWidgets('canVote false (the own player is not connected): the vote is ignored', (tester) async {
      final home = await pumpWithGodot(tester);
      final host = await hostAtScoreboard(tester);
      await openVote(tester, home);
      final container = hostContainer(tester);
      final taps = container.read(godotTapsProvider)!;
      expect(taps.canVote(), isTrue);

      ownClientOf(host).disconnect();
      await until(tester, () => !ownClientOf(host).snapshot.isConnected, () => 'The own player stayed connected');
      expect(taps.canVote(), isFalse);
      await tester.pump();
      expect(home.sent.last.voteHere, isFalse, reason: 'Godot hides the vote buttons while the own player cannot vote');

      home.input.add(const GodotInput(what: 'vote', index: 1));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      expect(container.read(nightVoteProvider)?.counts ?? const {}, isEmpty);
      expect(container.read(phoneVotePickProvider), isNull, reason: 'no pick is held for a vote that did not go');
      await finish(tester, host);
    });

    testWidgets('playsHere false ("Show on this device"): the vote is ignored and voteHere is false', (tester) async {
      final home = await pumpWithGodot(tester);
      // A phone that only shows the game has no player, so no night of its own to vote in: the taps are the check.
      final host = await enterHostMode(tester, choice: HostChoice.onDevice, gameList: false);
      final container = hostContainer(tester);
      final taps = container.read(godotTapsProvider)!;
      expect(taps.playsHere(), isFalse);
      expect(taps.canVote(), isFalse);
      expect(taps.myPick(), isNull);

      taps.vote('shapeRace:easy');
      home.input.add(const GodotInput(what: 'vote', index: 0));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      expect(container.read(phoneVotePickProvider), isNull);
      expect(home.sent.where((h) => h.voteHere == true), isEmpty, reason: 'never offered');
      await tester.runAsync(host.dispose);
    });

    testWidgets('start runs the screen\'s registered Start; with none registered nothing happens', (tester) async {
      await pumpWithGodot(tester);
      final host = await hostAtScoreboard(tester, picker: NightPicker.director);
      final container = hostContainer(tester);
      final taps = container.read(godotTapsProvider)!;
      final registry = container.read(party.godotStartRegistryProvider);
      var runs = 0;
      void start() => runs++;
      registry.register(start);
      taps.start();
      expect(runs, 1);
      registry.clear(start);
      taps.start();
      expect(runs, 1, reason: 'cleared: nothing runs');
      await finish(tester, host);
    });

    testWidgets('leave sends Godot to the back, and the phone is then away when hidden for more than 30 s', (
      tester,
    ) async {
      var nowMs = 0;
      final home = await pumpWithGodot(
        tester,
        extra: [
          phoneHostBuilderProvider.overrideWithValue(
            (inputs, {required playsHere}) => PhoneHost.live(inputs, playsHere: playsHere, nowMs: () => nowMs),
          ),
        ],
      );
      final host = await hostAtScoreboard(tester);
      await openVote(tester, home);
      final container = hostContainer(tester);
      expect(container.read(party.hostGodotInFrontProvider)(), isTrue, reason: 'Godot is in front');

      // Hidden while Godot is in front: present, as the TV's.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(host.away.value, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      home.input.add(const GodotInput(what: 'leave'));
      await tester.pump();
      expect(home.backs, 1);
      expect(container.read(party.hostGodotInFrontProvider)(), isFalse, reason: 'the 2D map home is in front now');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(host.away.value, isTrue, reason: 'host_away is sent: a real hide from the 2D map home');
      nowMs += 31000;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await until(tester, () => !host.away.value, () => 'The host did not come back');
      await finish(tester, host);
    });

    testWidgets('the hand-pick night stays 2D: Godot is never shown', (tester) async {
      final home = await pumpWithGodot(tester);
      final host = await hostAtScoreboard(tester, picker: NightPicker.host);
      await tester.pump(const Duration(seconds: 1));
      expect(home.sent, isEmpty);
      expect(home.front, isFalse);
      await finish(tester, host);
    });

    testWidgets('night over stays 2D: Godot is never shown', (tester) async {
      final home = await pumpWithGodot(tester);
      final host = await hostAtScoreboard(tester, roundsPlayed: 5);
      expect(hostContainer(tester).read(party.partyNightProvider)!.isOver, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(home.sent, isEmpty);
      expect(home.front, isFalse);
      await finish(tester, host);
    });

    testWidgets('stopping the host ends the Godot night', (tester) async {
      final home = await pumpWithGodot(tester);
      final host = await hostAtScoreboard(tester);
      await openVote(tester, home);
      final ends = home.ends;
      // What the host's stop does first (HostingNotifier.stop): the app no longer shows a game.
      hostContainer(tester).read(gameShownProvider.notifier).set(false);
      await tester.pump();
      expect(home.ends, greaterThan(ends), reason: 'the host stopped with Godot up: Godot is told the night is over');
      await finish(tester, host);
    });

    testWidgets('the night ending tells Godot', (tester) async {
      final home = await pumpWithGodot(tester);
      final host = await hostAtScoreboard(tester);
      await openVote(tester, home);
      final ends = home.ends;
      hostContainer(tester).read(party.partyNightProvider.notifier).end();
      await settle(tester);
      expect(home.ends, greaterThan(ends));
      await tester.runAsync(host.dispose);
    });
  });

  group('the map follows the Map setting (no GODOT_LOOK set)', () {
    // The phone's look comes from the Map setting, as the TV's does: Day shows the day map, Night the night map.
    testWidgets('Map Day: the first init says day', (tester) async {
      final home = await pumpWithGodot(
        tester,
        extra: [party.lookSettingsProvider.overrideWith(() => _MapTimeLook(party.MapTime.day))],
      );
      final host = await hostAtScoreboard(tester);
      await until(tester, () => home.looks.isNotEmpty, () => 'No init was sent: sent ${home.sent}');
      expect(home.looks.first, 'day');
      await finish(tester, host);
    });

    testWidgets('Map Night: the first init says night', (tester) async {
      final home = await pumpWithGodot(
        tester,
        extra: [party.lookSettingsProvider.overrideWith(() => _MapTimeLook(party.MapTime.night))],
      );
      final host = await hostAtScoreboard(tester);
      await until(tester, () => home.looks.isNotEmpty, () => 'No init was sent: sent ${home.sent}');
      expect(home.looks.first, 'night');
      await finish(tester, host);
    });
  });

  // The app's prepare provider (iOS only): the real map home on the phone's own overrides, with a fake surface that can
  // prepare. No widget is pumped: prepare runs real async work, so these are plain tests.
  group("the app's prepare provider", () {
    ProviderContainer phoneContainer({
      required bool keepsRunning,
      required _PrepareSurface surface,
      List<Override> extra = const [],
    }) {
      final dir = Directory.systemTemp.createTempSync('godot-phone-prepare-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final container = ProviderContainer(
        overrides: [
          ...phoneHostOverrides(directories: TempHostDirectories(dir)),
          godotHostEnabledProvider.overrideWithValue(true),
          godotKeepsRunningProvider.overrideWithValue(keepsRunning),
          godotRunStoreMakerProvider.overrideWithValue(() => party.GodotRunStore(dir: dir, version: '1.0.0')),
          phoneGodotSurfaceProvider.overrideWithValue(surface),
          ...extra,
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('null on Android (keep-running off)', () {
      final container = phoneContainer(keepsRunning: false, surface: _PrepareSurface());
      expect(container.read(phoneGodotPrepareProvider), isNull);
    });

    test('null when the 3D map is blocked (no map home)', () {
      final container = phoneContainer(
        keepsRunning: true,
        surface: _PrepareSurface(),
        extra: [godotMapHomeProvider.overrideWithValue(null)],
      );
      expect(container.read(phoneGodotPrepareProvider), isNull);
    });

    test('null when a test problem is armed', () {
      final container = phoneContainer(keepsRunning: true, surface: _PrepareSurface());
      container.read(godotTestProblemProvider.notifier).arm(GodotTestProblem.hang);
      expect(container.read(phoneGodotPrepareProvider), isNull);
    });

    test('not null on iOS, where the map home needs its prepare', () {
      final container = phoneContainer(keepsRunning: true, surface: _PrepareSurface());
      expect(container.read(phoneGodotPrepareProvider), isNotNull);
    });

    test(
      'runs once: the cover gets the words, the engine starts, the cover comes down, then the provider reads null',
      () async {
        final surface = _PrepareSurface();
        final container = phoneContainer(keepsRunning: true, surface: surface);
        final prepare = container.read(phoneGodotPrepareProvider)!;
        await prepare();
        expect(surface.calls, ['cover Getting the map ready...', 'start', 'uncover']);
        expect(container.read(phoneGodotPrepareProvider), isNull);
      },
    );
  });
}

/// A surface for the app's prepare tests: it records the cover, the start and the uncover, and its engine never starts
/// (start answers false), so a prepare ends at once.
final class _PrepareSurface implements party.GodotSurface, party.GodotPrepareSurface {
  final List<String> calls = [];

  @override
  Future<void> launch(int port, String token) async {}

  @override
  Future<void> front() async {}

  @override
  Future<void> back() async {}

  @override
  Future<void> park() async {}

  @override
  Future<void> finish() async {}

  @override
  Future<void> cover(String words) async => calls.add('cover $words');

  @override
  Future<bool> start(int port, String token) async {
    calls.add('start');
    return false;
  }

  @override
  Future<void> uncover() async => calls.add('uncover');
}

/// The Map setting fixed for a test: the look settings with only the map's time set.
final class _MapTimeLook extends party.LookSettingsNotifier {
  _MapTimeLook(this._mapTime);

  final party.MapTime _mapTime;

  @override
  party.LookSettings build() => party.LookSettings(mapTime: _mapTime);
}
