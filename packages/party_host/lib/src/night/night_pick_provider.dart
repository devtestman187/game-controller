import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../arena_settings_provider.dart';
import '../prefs.dart';
import '../providers.dart' show rallyOfferedProvider;
import 'city_night_provider.dart';
import 'director_input.dart';
import 'night_director.dart';
import 'night_pick.dart';
import 'night_played_store.dart';
import 'night_seats.dart';
import 'night_settings.dart';
import 'night_vote.dart';
import 'party_night.dart';
import 'playlist_picker.dart';
import 'shuffle_picker.dart';
import 'variant.dart';
import 'vote_round.dart';

/// The random source the night picks with; a test overrides it with a seeded one.
final nightRandomProvider = Provider<Random>((ref) => Random());

/// The night's pick for the round it is on, or null when the host picks (M17 plan 1.2): see [NightPickNotifier].
final nightPickProvider = NotifierProvider<NightPickNotifier, NightPick?>(NightPickNotifier.new);

/// Picks each round's game from the night's settings: the director, the Shuffle or the Playlist. Each pick is kept
/// with the variants played so far, which are saved on the host's prefs.
class NightPickNotifier extends Notifier<NightPick?> {
  /// The ids of the variants played this night, oldest first.
  List<String> _playedIds = const [];

  @override
  NightPick? build() {
    final store = NightPlayedStore(ref.watch(prefsProvider));
    // A saved played list belongs to a running night: with no night running, it is cleared rather than loaded.
    if (ref.read(partyNightProvider) == null) {
      _playedIds = const [];
      unawaited(store.clear());
    } else {
      _playedIds = store.load();
    }
    // A night that ends, or is dropped, takes its played list and its pick with it.
    ref.listen(partyNightProvider, (_, night) {
      if (night == null) _forgetNight();
    });
    return null;
  }

  /// The pick for [round] (counting from 1). Asked again for the round it is on, it gives the same pick. Null when the
  /// host picks the game, or when the pool has no game to play.
  NightPick? pickFor(int round) {
    final current = state;
    if (current?.round == round) return current;
    final settings = ref.read(nightSettingsProvider);
    final pick = switch (settings.picker) {
      NightPicker.host || NightPicker.rotating => null,
      NightPicker.vote => _votePick(round),
      NightPicker.director => _directorPick(round, settings),
      NightPicker.shuffle => _shufflePick(round, settings),
      NightPicker.playlist => _playlistPick(round, settings),
    };
    state = pick;
    if (pick != null) _record(pick);
    return pick;
  }

  /// Makes the pick for [next] ahead of its how-to card, so the scoreboard can name it ("Next: ..."). Not with the vote
  /// as picker: its pick waits for the vote's result. The night's flow asks it as the scoreboard begins, so it needs
  /// no screen on show; asked again, it gives the same pick.
  void prepareNext(int next) {
    if (ref.read(nightSettingsProvider).picker == NightPicker.vote) return;
    pickFor(next);
  }

  /// The director's pick for [round], from the pool and the night's totals so far.
  NightPick? _directorPick(int round, NightSettings settings) {
    final night = ref.read(partyNightProvider);
    final input = DirectorInput(
      pool: _pool(settings),
      played: _played(),
      totals: night?.totals.values.toList() ?? const [],
      min: settings.difficultyMin,
      max: settings.difficultyMax,
    );
    final pick = const NightDirector().pick(input, random: ref.read(nightRandomProvider));
    return pick == null ? null : NightPick(round: round, variant: pick.variant, reason: pick.reason);
  }

  /// The Shuffle's pick for [round]: a variant from the pool, with no repeats until every one has been played.
  NightPick? _shufflePick(int round, NightSettings settings) {
    final variant = const ShufflePicker().next(
      pool: _pool(settings),
      played: _played(),
      random: ref.read(nightRandomProvider),
    );
    return variant == null ? null : NightPick(round: round, variant: variant);
  }

  /// The Playlist's pick for [round]: the pool in its order, from the first round.
  NightPick? _playlistPick(int round, NightSettings settings) {
    final variant = PlaylistPicker(order: _pool(settings)).next(_playedIds.length);
    return variant == null ? null : NightPick(round: round, variant: variant);
  }

  /// The games a vote offers: up to [maxVoteCards] of the pool, not the one played last while another is left.
  List<Variant> voteOffer() =>
      offerFor(pool: _pool(ref.read(nightSettingsProvider)), played: _played(), random: ref.read(nightRandomProvider));

  /// The vote's pick for [round]: the game the settled vote chose, or, when no vote ran, a random one of the pool.
  NightPick? _votePick(int round) {
    final random = ref.read(nightRandomProvider);
    final variant =
        ref.read(nightVoteProvider.notifier).takeResult(round)?.variant ??
        settleVote(offered: voteOffer(), outcomes: const {}, random: random)?.variant;
    return variant == null ? null : NightPick(round: round, variant: variant);
  }

  /// Every launch variant, with each map's tier from the library as far as it has loaded.
  List<Variant> _launch() {
    final library = ref.read(arenaMapLibraryProvider).value;
    return launchVariants((mapId) => mapTierLevel(library, mapId));
  }

  /// The variants this night may play: the settings' pool and difficulty, in the games a night plays. On a City Rush
  /// night of 5 or more players (the roster frozen at night.start) no Shape Race below Medium is left, so when that
  /// empties the pool, the Bumper Round variants within the night's levels (whatever the game setting names) fill it.
  List<Variant> _pool(NightSettings settings) {
    final city = ref.read(cityNightProvider);
    final launch = _launch();
    final playable = playableGames(rallyOffered: ref.read(rallyOfferedProvider));
    return nightPoolFor(
      [
        for (final variant in variantPool(launch, settings))
          if (playable.contains(variant.game)) variant,
      ],
      cityRush: city != null,
      rosterSize: city?.playerIds.length ?? 0,
      fill: variantPool(launch, settings.copyWith(pool: const <String>{})),
    );
  }

  /// The variants played so far, as the pool's own variant objects, oldest first.
  List<Variant> _played() {
    final byId = {for (final variant in _launch()) variant.id: variant};
    return [for (final id in _playedIds) ?byId[id]];
  }

  /// Notes [pick] as played: its id is appended, saved, and the list is kept for the next round.
  void _record(NightPick pick) {
    _playedIds = [..._playedIds, pick.variant.id];
    unawaited(NightPlayedStore(ref.read(prefsProvider)).save(_playedIds));
  }

  /// Clears the played list and the pick when the night ends.
  void _forgetNight() {
    _playedIds = const [];
    state = null;
    unawaited(NightPlayedStore(ref.read(prefsProvider)).clear());
  }
}
