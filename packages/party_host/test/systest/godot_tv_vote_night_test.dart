import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_flow.dart' show NightStage;
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import 'city_rig.dart';
import 'godot_home_support.dart';
import 'systest_support.dart';

// S-godot-tv-vote-night: a whole vote night on a TV host with a fake Godot map home (the driver's last `home` message is
// kept). The TV test night (tv_test_app godot_night_tv_test.dart) plays this night, so the TV shows a map home at each
// visit: the vote cards on a scoreboard, and the Next card with its wait on a how-to card. The night's timers are fake
// (CityRig's scheduler never fires), so no wait runs out during a visit.

/// One map home the TV was sent: the stage it stood in and the message the driver last gave it.
final class _Visit {
  _Visit(this.stage, this.message);

  final NightStage stage;
  final Map<String, Object?>? message;
}

void main() {
  systestWidgets(
    'S-godot-tv-vote-night: a vote night shows the vote cards, the Next card with its wait, and 9 map homes',
    (tester) async {
      final home = KeepHome();
      late ProviderContainer container;
      final visits = <_Visit>[];

      await playWholeNight(
        tester,
        3,
        picker: NightPicker.vote,
        onOpen: (c) {
          container = c;
          c.read(Provider<void>((ref) => attachGodotHome(ref, home)));
        },
        atMapHome: (game) async {
          await tester.pump();
          final stage = container.read(nightFlowControllerProvider)!.flow.stage;
          visits.add(_Visit(stage, home.last));
        },
      );

      expect(visits, hasLength(9), reason: 'five how-to cards and four scoreboards: nine map home visits');
      expect(visits.every((v) => v.message != null), isTrue, reason: 'every visit was sent a home message');

      final scoreboards = [
        for (final v in visits)
          if (v.stage == NightStage.scoreboard) v.message!,
      ];
      final howTos = [
        for (final v in visits)
          if (v.stage == NightStage.howTo) v.message!,
      ];
      expect(scoreboards.any((m) => m.containsKey('vote')), isTrue, reason: 'a scoreboard frame carries the vote');
      expect(
        howTos.any((m) => m.containsKey('next') && m.containsKey('wait')),
        isTrue,
        reason: 'a how-to frame carries the Next card together with its wait',
      );
    },
  );
}
