part of 'night_start_screen.dart';

/// The start card's way into a night: the vote for round 1 if the picker is the vote, the night's start, the opening
/// (City Rush only), and round 1's route with the way back to this card. Split from the state class to keep its file
/// short; the behavior is the card's.
extension _NightStartFlow on _NightStartScreenState {
  /// Starts the night and runs [openFirst], which opens its round 1 and returns that route's future, or null when
  /// nothing opens. A host who comes back to this card with no round recorded has left the night unplayed, so it is
  /// dropped and the chips pick again (B-032), unless the host's long absence abandoned the first game (the abandon
  /// signal fired while it ran): then the night stays on this card; a night with a recorded round
  /// keeps its length as it always did (M14 r5 12). A route that replaces itself (the join screen's Start) hands its
  /// successor on, which [followRoute] waits for, so only the last route's pop counts as leaving. With the vote as
  /// picker the phones vote for round 1 first, and a Back there starts no night.
  ///
  /// A City Rush night shows its opening between the night's start and the flow's, so the flow stays at its setup and
  /// no round is on while it plays. [gameOne] names game 1 for the opening, or null when it is not known yet.
  ///
  /// A second press while the first start runs does nothing ([_isStarting]); every way out releases it.
  Future<void> _startNight(Future<Object?>? Function() openFirst, {VariantGame? Function()? gameOne}) async {
    if (_isStarting) return;
    _isStarting = true;
    try {
      if (ref.read(nightSettingsProvider).picker == NightPicker.vote) {
        final voted = await Navigator.of(context)
            .push<bool>(MaterialPageRoute(builder: (_) => const NightVoteScreen()));
        if (voted != true || !mounted) return;
      }
      final night = ref.read(partyNightProvider.notifier);
      night.start(length: _length, awards: _awards);
      _log(
        'Start the night: roster ${ref.read(gamePlayersProvider).length}, '
        'city created ${ref.read(cityNightProvider) == null ? 'no' : 'yes'}',
      );
      final city = ref.read(cityNightProvider);
      if (city != null) {
        await _showOpening(city, gameOne?.call());
        // A route that went with no pop (a system removal) is a Skip; with this card gone too, nothing continues.
        if (!mounted) {
          night.dropIfUnplayed();
          return;
        }
      }
      ref.read(nightFlowControllerProvider)?.startNow();
      final route = openFirst();
      var abandoned = false;
      void onAbandon() => abandoned = true;
      final signal = ref.read(hostAbandonProvider);
      Object? result;
      try {
        if (route != null) {
          signal.addListener(onAbandon);
          result = await followRoute(route);
        }
      } finally {
        signal.removeListener(onAbandon);
      }
      if (result == null && !abandoned) night.dropIfUnplayed();
    } finally {
      _isStarting = false;
    }
  }

  /// Plays the opening for [city] (frozen at the night's start) and waits for it. Only a run to its end marks the
  /// long version seen; a Skip, Back or a null pop does not.
  Future<void> _showOpening(CityNight city, VariantGame? gameOne) async {
    final seen = ref.read(openingLongSeenProvider.notifier);
    final plan = OpeningPlan.from(
      night: city,
      kids: ref.read(nightSettingsProvider).isKids,
      long: ref.read(openingIsLongProvider),
      gameOne: gameOne,
    );
    final snapshot = citySnapshot(city);
    final phones = OpeningBroadcaster.forHost(ref.read(gameHostProvider), ref.read(gamePlayersProvider), city)
      ?..start();
    try {
      final result = await Navigator.of(context).push<OpeningResult>(
        MaterialPageRoute(
          builder: (_) => OpeningStage(plan: plan, snapshot: snapshot),
        ),
      );
      if (result == OpeningResult.ranToEnd) seen.set(true);
    } finally {
      phones?.end(); // finish, Skip or an abort: the joined phones are told it is over
    }
  }
}
