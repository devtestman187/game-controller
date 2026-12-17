import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_provider.dart';

import 'city_rig.dart';
import 'systest_support.dart';

void main() {
  systestWidgets('atMapHome runs once per map home, before the step that leaves it', (tester) async {
    late ProviderContainer container;
    final calls = <String>[];
    await playWholeNight(
      tester,
      3,
      onOpen: (c) => container = c,
      atMapHome: (game) async {
        final stage = container.read(nightFlowControllerProvider)!.flow.stage;
        final stopActive = container.read(cityStopProvider) != null;
        calls.add('$game ${stage.name} stop=$stopActive');
      },
    );
    // By the driver's rule: each game's scoreboard shows until its stop starts, and from game 2 the how-to card shows
    // after the previous stop ended, until the round starts. Five scoreboards and four how-to cards, none during a stop.
    expect(calls, [
      '1 scoreboard stop=false',
      '2 howTo stop=false',
      '2 scoreboard stop=false',
      '3 howTo stop=false',
      '3 scoreboard stop=false',
      '4 howTo stop=false',
      '4 scoreboard stop=false',
      '5 howTo stop=false',
      '5 scoreboard stop=false',
    ]);
  });
}
