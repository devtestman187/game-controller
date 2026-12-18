import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../city/city_audio.dart';
import '../host_presence.dart' show hostGodotInFrontProvider;
import '../music_loop.dart';
import '../night/city_audio_provider.dart';
import '../providers.dart';
import '../sound.dart';
import '../sound_settings.dart';
import 'round_phase.dart';

part 'lobby_music_loops.dart';
part 'lobby_music_widgets.dart';

/// The host's music (M13 design section 8): the lobby's loop while a lobby is
/// open and no round is, and the round's own loop from the round's "go" to its
/// results, which speeds up as Shape Race's clock runs out.
///
/// A lobby is open while the game picker is ([LobbyHold]): anything pushed over
/// it still counts, so the Shape Race list, the puzzle settings, the join
/// screen, the stats and the settings keep it. A round is open while its screen
/// is ([RoundHold]): `PuzzleScreen` or `GameScreen`, their results and pause
/// included. So a round stops the lobby music the moment it opens, and it comes
/// back when the round's screens close to the join screen or the picker, Change
/// teams included — or while the Arena's screen sits on its waiting card, which
/// holds a round open but plays none (M14 bugs B-030). Every stage but the results the round's
/// screen enters says so afresh, so Play again's round gets its own music back
/// (M14 bugs B-029). The two never play together.
///
/// The round's music starts at the round's "go" ([RoundPhase.playing], which
/// `Pausable` publishes after the 3-2-1, or at once where there is no beat) and
/// follows the round's clock: `round`, then `round_hurry` at the puzzle's
/// `warningS` left, then `round_final` at `warningS / 3` ([MusicLoop.forRound]).
/// The Arena's rounds play their own piece instead: `arena`, then `arena_hurry`
/// at 15 s left on the Bumper Round's clock, then `arena_final` at 5 s
/// ([MusicLoop.forArena]); the race, with no clock, stays on `arena`.
/// The round's screen reports its clock and its results ([roundScreenOpened]
/// and the like); a tempo change starts the new loop at the same share and
/// cross-fades, so it sounds like the band speeding up.
///
/// A round that stands still (the beat, the pause menu, the host away, a phone
/// it waits for, all [RoundPhase.none] or [RoundPhase.ready]) pauses the music
/// where it is, and coming back carries on. The results end it with a short
/// fade instead, so `time_up` and `success` are heard clearly.
///
/// It is wanted when the Music setting isn't 0 and the app is shown: hidden or
/// paused it goes silent at once (Android would play it in the background
/// otherwise). The round's keeps its place while hidden, so a shown app
/// carries on from the same point as after the pause menu; the lobby's starts
/// again from the top, as it always has (R4 finding 8). Mute doesn't stop it:
/// it silences it through the volume, so unmuting carries on where the music
/// is. Changes settle after the frame, and only a change of what is wanted
/// reaches the player, so a route replaced in one frame (Play again, Change
/// teams) never stops and restarts the music.
///
/// It is a provider, disposed with the host's scope, and a loop still playing
/// stops with it, so the TV app and the phone host share it. Joined phones
/// mount neither the picker nor a round's screen, so they never play it.
class HostMusic {
  HostMusic(this._ref) {
    _shown = _isShown(WidgetsBinding.instance.lifecycleState);
    appShown = ValueNotifier<bool>(_shown);
    _lifecycle = AppLifecycleListener(onStateChange: _onState);
    _phase = _ref.read(roundPhaseProvider)..addListener(_onPhase);
  }

  /// A tempo change cross-fades over this long, so it sounds like the band
  /// speeding up rather than a new song (M13 design section 8, rule 3).
  static const switchFade = Duration(milliseconds: 120);

  /// The round's music fades out over this long when the results come, so
  /// `time_up` and `success` are heard clearly (design section 8, rule 2).
  static const resultsFade = Duration(milliseconds: 300);

  final Ref _ref;
  late final AppLifecycleListener _lifecycle;
  late final RoundPhaseSignal _phase;

  /// How many pickers ([LobbyHold]) and rounds ([RoundHold]) are open.
  int _lobbies = 0;
  int _rounds = 0;

  /// How many screens with music of their own hold the host's silent ([holdSilent]).
  int _silent = 0;

  /// The round's screen that reports its clock and its end, and what it last
  /// said: the time left, the puzzle's warning, and whether the results are up.
  /// A screen on its way out (Play again) says nothing over its replacement.
  Object? _roundWriter;
  int? _timeLeftMs;
  int _warningS = 0;
  bool _roundEnded = false;

  /// Whether the round that opened is the Arena's, whose clock is its own
  /// (M14 design section 7): `arena`, `arena_hurry` at 15 s and `arena_final`
  /// at 5 s, rather than the puzzle's warning.
  bool _arena = false;

  /// Whether the round's screen is on its waiting card: a round held open but
  /// not playing, which is the lobby's stage and plays its loop (M14 bugs
  /// B-030).
  bool _waiting = false;

  /// Whether the app is shown.
  bool _shown = true;

  /// Whether the app is in a hidden stretch, and whether that stretch began while the Godot map home was in front.
  /// Godot's activity takes the window, but the host is present: such a stretch counts as shown, so the music plays on
  /// under the 3D map home as under the 2D one.
  bool _hiddenStretch = false;
  bool _hiddenBehindGodot = false;

  /// The loop the player was given, or null when no music plays, and whether
  /// it is paused where it is.
  MusicLoop? _current;
  bool _paused = false;

  /// A settle waits for the frame's end: another change this frame joins it.
  bool _settling = false;

  /// The scope is gone: a settle still on its way has nothing left to tell.
  bool _disposed = false;

  /// The player the music is on, so [dispose] can stop it: once the scope is
  /// gone the provider may not be read.
  SoundPlayer? _playingOn;

  /// A picker opened: the music may start.
  void openLobby() {
    if (_disposed) return;
    _lobbies++;
    settle();
  }

  /// A picker went: with no other open, the music may stop.
  void closeLobby() {
    if (_disposed) return;
    if (_lobbies > 0) _lobbies--;
    settle();
  }

  /// A screen with music of its own is up (the map stop): nothing of the host's plays until every hold is
  /// [release]d, whatever a lobby or a round wants, so the two never overlap.
  void holdSilent() {
    if (_disposed) return;
    _silent++;
    settle();
  }

  /// A City Rush night's map (or its final reveal) is up and plays the city theme, so the lobby's loop stays off
  /// under it. A round still plays its own loop over it ([CityThemeHold] steps the theme aside for the round).
  void openCity() {
    if (_disposed) return;
    _city++;
    settle();
  }

  /// A [openCity] ended. With [after] it ends only once that long has passed: the theme is still fading out then, and
  /// the lobby's loop must not sound over it.
  void closeCity({Duration after = Duration.zero}) {
    if (_disposed) return;
    if (after > Duration.zero) {
      late final Timer timer;
      timer = Timer(after, () {
        _cityCloses.remove(timer);
        closeCity();
      });
      _cityCloses.add(timer);
      return;
    }
    if (_city > 0) _city--;
    settle();
  }

  /// How many city holds are up and not on their way out.
  int get cityHolds => _city - _cityCloses.length;

  /// How many city holds are up ([openCity]) and the closes waiting on a fade.
  int _city = 0;
  final _cityCloses = <Timer>[];

  /// Whether a round is open (its screen is up, results included): the city theme steps aside while it is.
  final roundOpen = ValueNotifier<bool>(false);

  /// Whether the app is shown: the city theme is paused (stopped) while it is hidden.
  late final ValueNotifier<bool> appShown;

  /// A [holdSilent] ended: with no other left, what is wanted plays again, the lobby's loop from the top.
  ///
  /// With [after], the hold ends only once that long has passed: the screen's own music is still fading out then,
  /// and the host's loop must not sound over it.
  void release({Duration after = Duration.zero}) {
    if (_disposed) return;
    if (after > Duration.zero) {
      late final Timer timer;
      timer = Timer(after, () {
        _releases.remove(timer);
        release();
      });
      _releases.add(timer);
      return;
    }
    if (_silent > 0) _silent--;
    settle();
  }

  /// Whether the next [release] ends the last hold: the screen going then is the one whose music should stop.
  bool get lastHold => _silent - _releases.length <= 1;

  /// Releases waiting on a fade ([release] with `after`).
  final _releases = <Timer>[];

  /// A round opened: the lobby's music stops, and the round's may start at its
  /// "go".
  void openRound() {
    if (_disposed) return;
    _rounds++;
    roundOpen.value = true;
    settle();
  }

  /// A round went: back on a lobby, the lobby's music may start again.
  void closeRound() {
    if (_disposed) return;
    if (_rounds > 0) _rounds--;
    roundOpen.value = _rounds > 0;
    settle();
  }

  /// A round's screen opened, or entered another of its stages: its clock and
  /// its end are [writer]'s to report from here, and the last round's end is
  /// forgot, so Play again's round gets its music back (M14 bugs B-029). The
  /// round's music starts at the round's own "go", so a Play again's round waits
  /// for its 3-2-1 like any other. [arena] says the round is the Arena's, which
  /// has its own piece and clock (M14 design section 7), and [waiting] that the
  /// screen is on its waiting card: the lobby's loop plays there while a lobby
  /// is open, as on the picker (M14 bugs B-030).
  void roundScreenOpened(Object writer, {bool arena = false, bool waiting = false}) {
    if (_disposed) return;
    _roundWriter = writer;
    _roundEnded = false;
    _timeLeftMs = null;
    _warningS = 0;
    _arena = arena;
    _waiting = waiting;
    settle();
  }

  /// [writer]'s round has [timeLeftMs] left on its clock and the puzzle's
  /// [warningS] warning: the tempo follows them (M13 design section 8, rule 3).
  /// The round's screen calls this every frame; only a change of tempo reaches
  /// the player.
  void roundScreenClock(Object writer, {required int timeLeftMs, required int warningS}) {
    if (_disposed || _roundEnded || !identical(writer, _roundWriter)) return;
    final before = _roundLoop;
    _timeLeftMs = timeLeftMs;
    _warningS = warningS;
    if (_roundLoop != before) _apply();
  }

  /// [writer]'s round ended (the results): its music fades out rather than
  /// pausing, so `time_up` and `success` are heard clearly.
  void roundEnded(Object writer) {
    if (_disposed || _roundEnded || !identical(writer, _roundWriter)) return;
    _roundEnded = true;
    _apply();
  }

  /// [writer]'s round's screen went: nothing of it speaks for the music again.
  void roundScreenClosed(Object writer) {
    if (_disposed || !identical(writer, _roundWriter)) return;
    _roundWriter = null;
    _timeLeftMs = null;
    _warningS = 0;
    _arena = false;
    _waiting = false;
    settle();
  }

  /// Applies a change after the frame, once the whole frame has said what it
  /// wants: the music stops and starts only when what is wanted changed.
  void settle() {
    if (_settling || _disposed) return;
    _settling = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _settling = false;
      _apply();
    });
    // A frame to settle in: a lifecycle change need not come with one.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Disposed with the host's scope: a loop still playing stops with it, rather
  /// than waiting on the engine's own teardown (M13 design section 8).
  void dispose() {
    _disposed = true;
    for (final timer in _releases) {
      timer.cancel();
    }
    _releases.clear();
    for (final timer in _cityCloses) {
      timer.cancel();
    }
    _cityCloses.clear();
    roundOpen.dispose();
    appShown.dispose();
    _phase.removeListener(_onPhase);
    _lifecycle.dispose();
    _playingOn?.stopLoop();
    _playingOn = null;
  }

  /// Whether the Music setting lets the host play anything: at 0% no music
  /// plays, in a lobby or in a round. Mute is the player's volume, so it leaves
  /// the music playing.
  bool get _musicOn => _ref.read(soundSettingsProvider).musicVolume > 0;

  /// The round's loop for the clock as it stands: the Arena's own three by its
  /// clock (M14 design section 7), else the puzzle's, which stay at
  /// [MusicLoop.round] while the round has no clock or no warning.
  MusicLoop get _roundLoop => _arena
      ? MusicLoop.forArena(timeLeftMs: _timeLeftMs)
      : MusicLoop.forRound(timeLeftMs: _timeLeftMs, warningS: _warningS);

  /// The loop wanted now, or null for no music: a round's while its round runs
  /// and isn't over, the lobby's while a lobby is open and no round plays. A
  /// screen on its waiting card holds a round open but plays none, so the
  /// lobby's loop is the one there (M14 bugs B-030).
  MusicLoop? get _wanted {
    if (_silent > 0) return null;
    if (_rounds > 0 && !_waiting) return _roundEnded || !_isPlayingRound ? null : _roundLoop;
    // A City Rush night's map has the city theme instead of the lobby's loop.
    return _lobbies > 0 && _city == 0 ? MusicLoop.lobby : null;
  }

  /// Whether the round runs: from its "go" ([RoundPhase.playing]) until the
  /// countdown, a pause, a wait or the results stop it.
  bool get _isPlayingRound => _phase.value == RoundPhase.playing;

  /// Starts, pauses, resumes, switches or stops the music now, if what is
  /// wanted changed.
  void _apply() {
    if (_disposed) return;
    final player = _ref.read(soundPlayerProvider);
    if (!_musicOn) return _stop(player, fade: Duration.zero);
    if (!_shown) return _hidden(player);
    if (_held(player)) return;
    final wanted = _wanted;
    if (wanted == _current) return _resume(player);
    if (wanted == null) return _stop(player, fade: _stopFade);
    _start(player, wanted);
  }

  /// The app is hidden: nothing is heard. A round keeps its place, so its loop
  /// pauses where it is and a shown app carries on from there, as after the
  /// pause menu (R4 finding 8). The lobby's stops, and starts again from the
  /// top when shown. A round whose results are up ends here as it would shown.
  void _hidden(SoundPlayer player) {
    if (_rounds == 0 || _roundEnded || !_isRoundLoop(_current)) {
      return _stop(player, fade: _stopFade);
    }
    _pause(player);
  }

  /// A round that stands still (the beat, a pause, a wait, the host away) keeps
  /// its music, paused where it is: true when the music is left as it is. The
  /// results are not a pause but the end ([_apply] stops them), and the lobby's
  /// loop is not the round's to keep.
  bool _held(SoundPlayer player) {
    if (_rounds == 0 || _roundEnded || _isPlayingRound || !_isRoundLoop(_current)) return false;
    _pause(player);
    return true;
  }

  /// Pauses the loop where it is, unless it already is: the round's music keeps
  /// its place for [_resume].
  void _pause(SoundPlayer player) {
    if (_paused) return;
    player.pauseLoop();
    _paused = true;
    _playingOn = player;
  }

  /// The fade to stop the music over: the results' short one once the round is
  /// over, at once otherwise.
  Duration get _stopFade => _roundEnded && _isRoundLoop(_current) ? resultsFade : Duration.zero;

  /// The loop wanted is the one playing: a pause left it, so it carries on.
  void _resume(SoundPlayer player) {
    if (!_paused) return;
    player.resumeLoop();
    _paused = false;
    _playingOn = player;
  }

  /// Starts [loop], at the place the old one had reached and cross-faded when
  /// it is another of the round's tempos (design section 8, rule 3).
  void _start(SoundPlayer player, MusicLoop loop) {
    final switching = _isRoundLoop(_current) && _isRoundLoop(loop);
    // The lobby's loop and the round's never play together: the one leaving
    // stops before the other starts.
    if (_current != null && !switching) player.stopLoop();
    final double at = switching ? player.loopShare ?? 0 : 0;
    player.playLoop(loop.eventName, at: at, fade: switching ? switchFade : Duration.zero);
    _current = loop;
    _paused = false;
    _playingOn = player;
  }

  void _stop(SoundPlayer player, {required Duration fade}) {
    if (_current == null && !_paused) return;
    player.stopLoop(fade: fade);
    _current = null;
    _paused = false;
    _playingOn = null;
  }

  /// The round's phase changed: the music starts, pauses or carries on with it.
  void _onPhase() {
    if (_disposed) return;
    _apply();
  }

  void _onState(AppLifecycleState state) {
    final reportedShown = _isShown(state);
    if (reportedShown) {
      _hiddenStretch = false;
      _hiddenBehindGodot = false;
    } else if (!_hiddenStretch) {
      _hiddenStretch = true;
      _hiddenBehindGodot = _ref.read(hostGodotInFrontProvider)();
    }
    final shown = reportedShown || _hiddenBehindGodot;
    if (shown == _shown) return;
    _shown = shown;
    appShown.value = shown;
    if (shown) {
      settle();
      return;
    }
    // No frame is drawn while the app is hidden, so a pause left to the frame's
    // end would never come and the music would play on in the background (M13
    // section 8, Android): it goes quiet at once.
    _apply();
  }
}

/// The host's music, for the host's screens: the TV app and the phone host
/// share it, and it is disposed with the host's scope. It keeps the lobby
/// music's provider name, its first job (M13 step 7).
final lobbyMusicProvider = Provider<HostMusic>((ref) {
  final music = HostMusic(ref);
  // Music turned to 0 stops it (in a lobby or a round), and turned up starts
  // it again.
  ref.listen(soundSettingsProvider.select((s) => s.musicVolume > 0), (_, _) => music.settle());
  ref.onDispose(music.dispose);
  return music;
});
