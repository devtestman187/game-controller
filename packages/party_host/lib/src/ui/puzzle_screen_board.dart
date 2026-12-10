part of 'puzzle_screen.dart';

/// The round's body: the board, the results over it and the confetti.
extension _PuzzleBoard on _PuzzleScreenState {
  /// The board, the results over it, and the play hint, with the players' own
  /// [characters] drawn on it.
  Widget _screen(Puzzle? puzzle, MatchResult? result, Map<int, ToyCharacter> characters) => Scaffold(
    body: SafeArea(
      child: puzzle == null
          ? const Center(child: CircularProgressIndicator())
          : Pausable(
              enabled: result == null,
              // Someone watching can't pause the players.
              players: widget.teams.keys.toSet(),
              builder: (context, paused) => Stack(
                children: [
                  Positioned.fill(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        // Where this app draws its own pad over the game, and
                        // its density: the round keeps the mirror clear of both
                        // (m12-opponent-mirror rules 3, 7 and 8; no pad, none).
                        final pad = padClearanceFor(context, ref.watch(hostPadProvider), box.biggest);
                        final night = ref.read(partyNightProvider);
                        final numbers = nightRoundNumbers(night);
                        return PuzzlePlayView(
                          key: _play,
                          host: ref.read(gameHostProvider),
                          puzzle: puzzle,
                          teams: widget.teams,
                          random: _random,
                          target: _target,
                          hosting: _hosting,
                          camera: _camera,
                          wholeIfNoMirror: ref.watch(wholeMatchProvider),
                          padRects: pad.rects,
                          hudRects: pad.hudRects,
                          pxPerMm: pad.pxPerMm,
                          match: widget.match,
                          paused: paused || _nightPause.isPaused,
                          abandon: ref.read(hostAbandonProvider),
                          settings: _roundSettings,
                          // The host's tags (M14): a night's round number,
                          // read as the round starts.
                          roundTags: nightRoundTags(night),
                          round: numbers?.round,
                          rounds: numbers?.rounds,
                          characters: characters,
                          onFinished: _finished,
                          onClock: _clocked,
                        );
                      },
                    ),
                  ),
                  Positioned.fill(
                    child: PresentConfetti(tracker: _present, paused: paused || _nightPause.isPaused),
                  ),
                  if (_cardShown && result != null)
                    // The results cover the board (it stays mounted: the results' photos are its last frame) and are
                    // drawn in the host's frame, so their way on is always on screen.
                    Positioned.fill(
                      child: _Results(
                        result: result,
                        teams: widget.teams,
                        total: puzzle.pieces.length,
                        menu: _menu,
                        onChangeTeams: _changeTeams,
                        night: ref.read(partyNightProvider) != null,
                        lastRound: ref.read(partyNightProvider)?.isNextRoundTheLast ?? false,
                        onEndNight: _endNight,
                        // The phone host's party menu ends the night; the TV has no other route.
                        showEndNight: !ref.read(hostServiceProvider).shareView,
                        puzzle: puzzle,
                        match: _play.currentState?.match,
                        times: _times,
                        present: _present,
                      ),
                    ),
                ],
              ),
            ),
    ),
  );
}
