part of 'lobby_music.dart';

/// Holds a lobby open while it is mounted (M13 design section 8): the game
/// picker's body. Anything pushed over the picker still counts, so the music
/// carries on unbroken to the join screen.
class LobbyHold extends ConsumerStatefulWidget {
  const LobbyHold({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<LobbyHold> createState() => _LobbyHoldState();
}

class _LobbyHoldState extends ConsumerState<LobbyHold> {
  late final HostMusic _music;

  @override
  void initState() {
    super.initState();
    _music = ref.read(lobbyMusicProvider)..openLobby();
  }

  @override
  void dispose() {
    _music.closeLobby();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Holds a round open while it is mounted (M13 design section 8):
/// `PuzzleScreen` and `GameScreen`, their results and pause included. The
/// lobby's music stops while a round is on and the round's own plays from its
/// "go" (`PuzzleScreen` reports the clock), and the lobby's comes back when the
/// round closes.
class RoundHold extends ConsumerStatefulWidget {
  const RoundHold({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<RoundHold> createState() => _RoundHoldState();
}

class _RoundHoldState extends ConsumerState<RoundHold> {
  late final HostMusic _music;

  @override
  void initState() {
    super.initState();
    _music = ref.read(lobbyMusicProvider)..openRound();
  }

  @override
  void dispose() {
    _music.closeRound();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// How the city theme comes in on the map, goes out under a game, and goes when the last map screen leaves.
const cityThemeFadeIn = Duration(milliseconds: 1500);
const cityThemeFadeOut = Duration(seconds: 1);
const cityThemeLeaveFade = Duration(milliseconds: 300);

/// Holds the City Rush night's map open while it is mounted (the map home, the night's final reveal): the city theme
/// plays under it, groove and harmony with the lead as [leadUp] says, and the lobby's loop never does.
///
/// The theme follows the round's state and not the screen's visibility, so a dialog over the map never cuts it: it
/// fades out over 1 s when a round opens ([HostMusic.roundOpen], results included), comes back in over 1.5 s when the
/// round closes, and stops while the app is hidden (a shown app starts it again). A starting theme that already plays
/// is left alone, so one screen replacing another keeps it. The last hold to go fades the theme out and keeps the
/// lobby's loop off until the fade ends.
class CityThemeHold extends ConsumerStatefulWidget {
  const CityThemeHold({required this.child, this.leadUp = false, super.key});

  final Widget child;

  /// Whether the lead stem sounds under this screen (the night's final reveal and map). The stop's panel moves the lead
  /// at its own reveal.
  final bool leadUp;

  @override
  ConsumerState<CityThemeHold> createState() => _CityThemeHoldState();
}

class _CityThemeHoldState extends ConsumerState<CityThemeHold> {
  late final HostMusic _music;
  CityAudio? _audio;

  @override
  void initState() {
    super.initState();
    // Both are kept here, since dispose can't read providers.
    _music = ref.read(lobbyMusicProvider)..openCity();
    try {
      _audio = ref.read(cityAudioProvider);
    } catch (_) {
      // The sound engine is not up: the map plays without its music.
    }
    _audio?.setLeadUp(widget.leadUp);
    _music.roundOpen.addListener(_sync);
    _music.appShown.addListener(_sync);
    _sync();
  }

  @override
  void didUpdateWidget(CityThemeHold old) {
    super.didUpdateWidget(old);
    if (old.leadUp != widget.leadUp) _audio?.setLeadUp(widget.leadUp);
  }

  @override
  void dispose() {
    _music.roundOpen.removeListener(_sync);
    _music.appShown.removeListener(_sync);
    final last = _music.cityHolds <= 1;
    if (last) {
      try {
        _audio?.stop(fade: cityThemeLeaveFade);
      } catch (_) {
        // The sound engine restarted under the map: its old handles are gone, and the hold must still let go.
      }
    }
    _music.closeCity(after: last ? cityThemeLeaveFade : Duration.zero);
    super.dispose();
  }

  /// Puts the theme where the round and the app say: out under a round, off while hidden, else playing.
  void _sync() {
    final audio = _audio;
    if (audio == null) return;
    try {
      if (!_music.appShown.value) {
        audio.stop();
      } else if (_music.roundOpen.value) {
        audio.stop(fade: cityThemeFadeOut);
      } else {
        audio.startTheme(fadeIn: cityThemeFadeIn);
      }
    } catch (_) {
      // The sound engine restarted: the next change of state tries again.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
