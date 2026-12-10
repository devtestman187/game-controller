import 'dart:async';
import 'dart:math' as math;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_grid.dart'
    show CityCamera, cityCellCentreUnits, cityRoadCells, cityTileUnits;
import 'package:party_host/src/city/board.dart' show Gate, GateKind;
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart' show citySnapshot;
import 'package:party_host/src/city/gate_round.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/testing.dart' show FakeHostService, FakeSoundPlayer, sampleState;
import 'package:shared_preferences/shared_preferences.dart';

import '../support/all_looks.dart';
import '../support/countdown_rig.dart';
import '../support/night_harness.dart';
import '../support/readability_probe.dart';
import '../support/toy_fonts.dart';
import '../systest/city_rig.dart';
import '../systest/maphome_tv_support.dart' show everyoneSaves, gameScreenOverrides, mountInDevice, openTv, playGame;
import '../systest/systest_support.dart' show systestWidgets;

/// The City Rush readability measuring test (slice 2a of the age-6 readability plan): every City Rush host screen is
/// drawn at 640x360, 844x390, 1280x800 and 1920x1080 and every text on it is measured by the readability probe
/// (test/support/readability_probe.dart): drawn size in logical px, lines, cut off, overlaps. The table goes to
/// `build/readability/table.md`.
///
/// [knownFailures] lists today's failing rows; the test fails on any failing row not listed, and on any listed key that
/// now passes (or has no row) with the message "remove KEY" (the key itself). A later slice that fixes a row removes its key; a listed
/// row that now passes shows "now passes" in the table.
///
/// Key format: `screen|size|text`. Each drawn copy of a text is its own row: when the same text shows more than once on
/// one screen and size, the first copy keeps the plain key and copy n (n >= 2) ends in `|#n`, for example
/// `stop-rail-4|1280x800|2|#2`. A text whose font size nothing resolves (no span size, no inherited default style) is a failing
/// row with reason "font".
///
/// Canvas text: the map's place pills ("Cog Hill", "Center Plaza") and the Bolts strip numbers are measured through the
/// test seam in city_marks.dart (see the probe); the strip shows only in the map-strip-4 and map-strip-8 scenes.
///
/// NOT COVERED (also in the table's header): the HUD at a real phone pixel ratio (the pictures run at ratio 1); canvas text
/// other than the pills and Bolts numbers (the gate marker, the plan chip, the opening's name tags).
const notCovered = <String>[
  'canvas text other than place pills and Bolts strip numbers (gate marker, plan chip, opening name tags)',
  'phone pixel ratio above 1 (the pictures run at ratio 1)',
];

/// Exact keys (screen|size|text) of the rows that fail today.
const knownFailures = <String>{
  'home-shuffle|640x360|Next: Bumper Round',
  'home-shuffle|844x390|Next: Bumper Round',
  'home-shuffle|1280x800|Round 2',
  'home-shuffle|1920x1080|Round 2',
  'home-8|640x360|Next: Bumper Round',
  'home-8|844x390|Next: Bumper Round',
  'home-8|1280x800|Round 2',
  'home-8|1920x1080|Round 2',
  'home-last-round|640x360|Next: Bumper Round',
  'home-last-round|640x360|4',
  'home-last-round|640x360|Last round: double points!',
  'home-last-round|844x390|Next: Bumper Round',
  'home-last-round|1280x800|Last round: double points!',
  'home-last-round|1280x800|Round 5',
  'home-last-round|1920x1080|Round 5',
  'stop-rail-4|1280x800|1',
  'stop-rail-4|1280x800|Mia',
  'stop-rail-4|1280x800|5 to go',
  'stop-rail-4|1280x800|6',
  'stop-rail-4|1280x800|Choosing',
  'stop-rail-4|1280x800|2',
  'stop-rail-4|1280x800|Maximilian',
  'stop-rail-4|1280x800|0',
  'stop-rail-4|1280x800|Ava',
  'stop-rail-4|1280x800|Leo',
  'stop-rail-4|1280x800|Shop: on your phone',
  'stop-rail-4|1280x800|Built road',
  'stop-rail-4|1280x800|Not built yet',
  'stop-rail-4|1280x800|Time',
  'stop-rail-4|1280x800|+2',
  'stop-rail-4|1920x1080|2',
  'stop-rail-4|1920x1080|Maximilian',
  'stop-rail-4|1920x1080|0',
  'stop-rail-8|1280x800|1',
  'stop-rail-8|1280x800|Mia',
  'stop-rail-8|1280x800|5 to go',
  'stop-rail-8|1280x800|4',
  'stop-rail-8|1280x800|Choosing',
  'stop-rail-8|1280x800|2',
  'stop-rail-8|1280x800|Maximilian',
  'stop-rail-8|1280x800|0',
  'stop-rail-8|1280x800|Ava',
  'stop-rail-8|1280x800|Leo',
  'stop-rail-8|1280x800|Zed',
  'stop-rail-8|1280x800|Kim',
  'stop-rail-8|1280x800|Ivy',
  'stop-rail-8|1280x800|Tess',
  'stop-rail-8|1280x800|0 of 8 locked in',
  'stop-rail-8|1280x800|Time',
  'stop-rail-8|1280x800|+2',
  'stop-rail-8|1920x1080|2',
  'stop-rail-8|1920x1080|Maximilian',
  'stop-rail-8|1920x1080|0',
  'stop-no-seat|640x360|1',
  'stop-no-seat|640x360|Mia',
  'stop-no-seat|640x360|5 to go',
  'stop-no-seat|640x360|6',
  'stop-no-seat|640x360|Choosing',
  'stop-no-seat|640x360|2',
  'stop-no-seat|640x360|Maximilian',
  'stop-no-seat|640x360|0',
  'stop-no-seat|640x360|Ava',
  'stop-no-seat|640x360|Leo',
  'stop-no-seat|640x360|Shop: on your phone',
  'stop-no-seat|640x360|0 of 4 locked in',
  'stop-no-seat|640x360|Built road',
  'stop-no-seat|640x360|Not built yet',
  'stop-no-seat|844x390|1',
  'stop-no-seat|844x390|Mia',
  'stop-no-seat|844x390|5 to go',
  'stop-no-seat|844x390|6',
  'stop-no-seat|844x390|Choosing',
  'stop-no-seat|844x390|2',
  'stop-no-seat|844x390|Maximilian',
  'stop-no-seat|844x390|0',
  'stop-no-seat|844x390|Ava',
  'stop-no-seat|844x390|Leo',
  'stop-no-seat|844x390|Shop: on your phone',
  'stop-no-seat|844x390|0 of 4 locked in',
  'stop-no-seat|844x390|Built road',
  'stop-no-seat|844x390|Not built yet',
  'stop-no-seat|1280x800|2',
  'stop-no-seat|1280x800|Maximilian',
  'stop-no-seat|1280x800|0',
  'stop-countdown|640x360|Building in',
  'stop-countdown|844x390|Building in',
  'stop-countdown|1280x800|1',
  'stop-countdown|1280x800|Mia',
  'stop-countdown|1280x800|5 to go',
  'stop-countdown|1280x800|6',
  'stop-countdown|1280x800|2',
  'stop-countdown|1280x800|Maximilian',
  'stop-countdown|1280x800|0',
  'stop-countdown|1280x800|Ava',
  'stop-countdown|1280x800|Leo',
  'stop-countdown|1280x800|Shop: on your phone',
  'stop-countdown|1280x800|Built road',
  'stop-countdown|1280x800|Not built yet',
  'stop-countdown|1280x800|Building in',
  'stop-countdown|1280x800|Time',
  'stop-countdown|1280x800|3 Bolts',
  'stop-countdown|1280x800|+2',
  'stop-countdown|1280x800|Locked in',
  'stop-countdown|1920x1080|Building in',
  'stop-token-tap|640x360|1st, 4 to go',
  'stop-token-tap|640x360|0 Bolts',
  'stop-token-tap|844x390|1st, 4 to go',
  'stop-token-tap|844x390|0 Bolts',
  'stop-token-tap|1280x800|1',
  'stop-token-tap|1280x800|Mia',
  'stop-token-tap|1280x800|4 to go',
  'stop-token-tap|1280x800|0',
  'stop-token-tap|1280x800|Choosing',
  'stop-token-tap|1280x800|2',
  'stop-token-tap|1280x800|Maximilian',
  'stop-token-tap|1280x800|5 to go',
  'stop-token-tap|1280x800|Ava',
  'stop-token-tap|1280x800|Leo',
  'stop-token-tap|1280x800|Shop: on your phone',
  'stop-token-tap|1280x800|Built road',
  'stop-token-tap|1280x800|Not built yet',
  'stop-token-tap|1280x800|Time',
  'stop-token-tap|1280x800|Need 3',
  'stop-token-tap|1280x800|have 0',
  'stop-token-tap|1280x800|+2',
  'stop-token-tap|1920x1080|2',
  'stop-token-tap|1920x1080|Maximilian',
  'stop-token-tap|1920x1080|5 to go',
  'stop-gate-tap|1280x800|1',
  'stop-gate-tap|1280x800|Mia',
  'stop-gate-tap|1280x800|4 to go',
  'stop-gate-tap|1280x800|0',
  'stop-gate-tap|1280x800|Choosing',
  'stop-gate-tap|1280x800|2',
  'stop-gate-tap|1280x800|Maximilian',
  'stop-gate-tap|1280x800|5 to go',
  'stop-gate-tap|1280x800|Ava',
  'stop-gate-tap|1280x800|Leo',
  'stop-gate-tap|1280x800|Shop: on your phone',
  'stop-gate-tap|1280x800|Built road',
  'stop-gate-tap|1280x800|Not built yet',
  'stop-gate-tap|1280x800|Time',
  'stop-gate-tap|1280x800|No tile',
  'stop-gate-tap|1280x800|3 Bolts',
  'stop-gate-tap|1280x800|+2',
  'stop-gate-tap|1920x1080|2',
  'stop-gate-tap|1920x1080|Maximilian',
  'stop-gate-tap|1920x1080|5 to go',
  'stop-last-round-banner|1280x800|1',
  'stop-last-round-banner|1280x800|Mia',
  'stop-last-round-banner|1280x800|5 to go',
  'stop-last-round-banner|1280x800|26',
  'stop-last-round-banner|1280x800|Choosing',
  'stop-last-round-banner|1280x800|2',
  'stop-last-round-banner|1280x800|Maximilian',
  'stop-last-round-banner|1280x800|20',
  'stop-last-round-banner|1280x800|Ava',
  'stop-last-round-banner|1280x800|Leo',
  'stop-last-round-banner|1280x800|Shop: on your phone',
  'stop-last-round-banner|1280x800|Last round: double points!',
  'stop-last-round-banner|1280x800|Mia, Maximilian, Ava and Leo won the round',
  'stop-last-round-banner|1280x800|Built road',
  'stop-last-round-banner|1280x800|Not built yet',
  'stop-last-round-banner|1280x800|Time',
  'stop-last-round-banner|1280x800|3 Bolts',
  'stop-last-round-banner|1280x800|+2',
  'stop-last-round-banner|1920x1080|2',
  'stop-last-round-banner|1920x1080|Maximilian',
  'stop-last-round-banner|1920x1080|20',
  'stop-last-round-banner|1920x1080|Last round: double points!',
  'stop-last-round-banner|1920x1080|Mia, Maximilian, Ava and Leo won the round',
  'stop-banner-gate-pick|640x360|Mia won game 3. A gate blocks one rival\'s next tile.',
  'stop-banner-gate-pick|844x390|Mia won game 3. A gate blocks one rival\'s next tile.',
  'stop-banner-gate-pick|1280x800|1',
  'stop-banner-gate-pick|1280x800|Mia',
  'stop-banner-gate-pick|1280x800|5 to go',
  'stop-banner-gate-pick|1280x800|5',
  'stop-banner-gate-pick|1280x800|Choosing',
  'stop-banner-gate-pick|1280x800|2',
  'stop-banner-gate-pick|1280x800|Maximilian',
  'stop-banner-gate-pick|1280x800|3',
  'stop-banner-gate-pick|1280x800|Ava',
  'stop-banner-gate-pick|1280x800|Shop: on your phone',
  'stop-banner-gate-pick|1280x800|Mia picks who gets the gate!',
  'stop-banner-gate-pick|1280x800|Mia won game 3. A gate blocks one rival\'s next tile.',
  'stop-banner-gate-pick|1280x800|Built road',
  'stop-banner-gate-pick|1280x800|Not built yet',
  'stop-banner-gate-pick|1280x800|Time',
  'stop-banner-gate-pick|1920x1080|2',
  'stop-banner-gate-pick|1920x1080|Maximilian',
  'stop-banner-gate-pick|1920x1080|3',
  'stop-banner-gate-pick|1920x1080|Mia picks who gets the gate!',
  'stop-banner-gate-pick|1920x1080|Mia won game 3. A gate blocks one rival\'s next tile.',
  'reveal-gate-opened-4|640x360|Ava opened Mia\'s bridge',
  'reveal-gate-opened-4|640x360|1',
  'reveal-gate-opened-4|640x360|Mia',
  'reveal-gate-opened-4|640x360|5 to go',
  'reveal-gate-opened-4|640x360|7',
  'reveal-gate-opened-4|640x360|+2 Bolts',
  'reveal-gate-opened-4|640x360|2',
  'reveal-gate-opened-4|640x360|Maximilian',
  'reveal-gate-opened-4|640x360|5',
  'reveal-gate-opened-4|640x360|4',
  'reveal-gate-opened-4|640x360|Ava',
  'reveal-gate-opened-4|640x360|3',
  'reveal-gate-opened-4|640x360|Leo',
  'reveal-gate-opened-4|640x360|Closest to the Plaza leads',
  'reveal-gate-opened-4|844x390|Ava opened Mia\'s bridge',
  'reveal-gate-opened-4|844x390|1',
  'reveal-gate-opened-4|844x390|Mia',
  'reveal-gate-opened-4|844x390|5 to go',
  'reveal-gate-opened-4|844x390|7',
  'reveal-gate-opened-4|844x390|+2 Bolts',
  'reveal-gate-opened-4|844x390|2',
  'reveal-gate-opened-4|844x390|Maximilian',
  'reveal-gate-opened-4|844x390|5',
  'reveal-gate-opened-4|844x390|4',
  'reveal-gate-opened-4|844x390|Ava',
  'reveal-gate-opened-4|844x390|3',
  'reveal-gate-opened-4|844x390|Leo',
  'reveal-gate-opened-4|844x390|Closest to the Plaza leads',
  'reveal-gate-opened-4|1280x800|2',
  'reveal-gate-opened-4|1280x800|Maximilian',
  'reveal-gate-opened-4|1280x800|5',
  'reveal-gate-closed-8|640x360|Mia put a gate on Ava\'s road',
  'reveal-gate-closed-8|640x360|1',
  'reveal-gate-closed-8|640x360|Mia',
  'reveal-gate-closed-8|640x360|5 to go',
  'reveal-gate-closed-8|640x360|7',
  'reveal-gate-closed-8|640x360|+2 Bolts',
  'reveal-gate-closed-8|640x360|2',
  'reveal-gate-closed-8|640x360|Maximilian',
  'reveal-gate-closed-8|640x360|5',
  'reveal-gate-closed-8|640x360|3',
  'reveal-gate-closed-8|640x360|Ava',
  'reveal-gate-closed-8|640x360|4',
  'reveal-gate-closed-8|640x360|Leo',
  'reveal-gate-closed-8|640x360|Zed',
  'reveal-gate-closed-8|640x360|Kim',
  'reveal-gate-closed-8|640x360|Ivy',
  'reveal-gate-closed-8|640x360|Tess',
  'reveal-gate-closed-8|640x360|Closest to the Plaza leads',
  'reveal-gate-closed-8|844x390|Mia put a gate on Ava\'s road',
  'reveal-gate-closed-8|844x390|1',
  'reveal-gate-closed-8|844x390|Mia',
  'reveal-gate-closed-8|844x390|5 to go',
  'reveal-gate-closed-8|844x390|7',
  'reveal-gate-closed-8|844x390|+2 Bolts',
  'reveal-gate-closed-8|844x390|2',
  'reveal-gate-closed-8|844x390|Maximilian',
  'reveal-gate-closed-8|844x390|5',
  'reveal-gate-closed-8|844x390|3',
  'reveal-gate-closed-8|844x390|Ava',
  'reveal-gate-closed-8|844x390|4',
  'reveal-gate-closed-8|844x390|Leo',
  'reveal-gate-closed-8|844x390|Zed',
  'reveal-gate-closed-8|844x390|Kim',
  'reveal-gate-closed-8|844x390|Ivy',
  'reveal-gate-closed-8|844x390|Tess',
  'reveal-gate-closed-8|844x390|Closest to the Plaza leads',
  'reveal-gate-closed-8|1280x800|2',
  'reveal-gate-closed-8|1280x800|Maximilian',
  'reveal-gate-closed-8|1280x800|5',
  // s2c exposed: the second and later copies of a text that fail (each copy is its own row now; `|#n` is copy n).
  'home-last-round|640x360|Phone phon|#3',
  'home-last-round|640x360|5 to go|#4',
  'stop-rail-4|1280x800|5 to go|#2',
  'stop-rail-4|1280x800|Choosing|#2',
  'stop-rail-4|1280x800|2|#2',
  'stop-rail-4|1280x800|5 to go|#3',
  'stop-rail-4|1280x800|0|#2',
  'stop-rail-4|1280x800|Choosing|#3',
  'stop-rail-4|1280x800|2|#3',
  'stop-rail-4|1280x800|5 to go|#4',
  'stop-rail-4|1280x800|0|#3',
  'stop-rail-4|1280x800|Choosing|#4',
  'stop-rail-4|1280x800|30|#2',
  'stop-rail-4|1280x800|6 Bolts|#2',
  'stop-rail-4|1920x1080|5 to go|#2',
  'stop-rail-4|1920x1080|Choosing|#2',
  'stop-rail-8|1280x800|5 to go|#2',
  'stop-rail-8|1280x800|Choosing|#2',
  'stop-rail-8|1280x800|2|#2',
  'stop-rail-8|1280x800|5 to go|#3',
  'stop-rail-8|1280x800|0|#2',
  'stop-rail-8|1280x800|Choosing|#3',
  'stop-rail-8|1280x800|2|#3',
  'stop-rail-8|1280x800|5 to go|#4',
  'stop-rail-8|1280x800|0|#3',
  'stop-rail-8|1280x800|Choosing|#4',
  'stop-rail-8|1280x800|2|#4',
  'stop-rail-8|1280x800|5 to go|#5',
  'stop-rail-8|1280x800|0|#4',
  'stop-rail-8|1280x800|Choosing|#5',
  'stop-rail-8|1280x800|2|#5',
  'stop-rail-8|1280x800|5 to go|#6',
  'stop-rail-8|1280x800|0|#5',
  'stop-rail-8|1280x800|Choosing|#6',
  'stop-rail-8|1280x800|2|#6',
  'stop-rail-8|1280x800|5 to go|#7',
  'stop-rail-8|1280x800|0|#6',
  'stop-rail-8|1280x800|Choosing|#7',
  'stop-rail-8|1280x800|2|#7',
  'stop-rail-8|1280x800|5 to go|#8',
  'stop-rail-8|1280x800|0|#7',
  'stop-rail-8|1280x800|Choosing|#8',
  'stop-rail-8|1280x800|30|#2',
  'stop-rail-8|1280x800|4 Bolts|#2',
  'stop-rail-8|1920x1080|5 to go|#2',
  'stop-rail-8|1920x1080|Choosing|#2',
  'stop-no-seat|640x360|5 to go|#2',
  'stop-no-seat|640x360|Choosing|#2',
  'stop-no-seat|640x360|2|#2',
  'stop-no-seat|640x360|5 to go|#3',
  'stop-no-seat|640x360|0|#2',
  'stop-no-seat|640x360|Choosing|#3',
  'stop-no-seat|640x360|2|#3',
  'stop-no-seat|640x360|5 to go|#4',
  'stop-no-seat|640x360|0|#3',
  'stop-no-seat|640x360|Choosing|#4',
  'stop-no-seat|844x390|5 to go|#2',
  'stop-no-seat|844x390|Choosing|#2',
  'stop-no-seat|844x390|2|#2',
  'stop-no-seat|844x390|5 to go|#3',
  'stop-no-seat|844x390|0|#2',
  'stop-no-seat|844x390|Choosing|#3',
  'stop-no-seat|844x390|2|#3',
  'stop-no-seat|844x390|5 to go|#4',
  'stop-no-seat|844x390|0|#3',
  'stop-no-seat|844x390|Choosing|#4',
  'stop-no-seat|1280x800|5 to go|#2',
  'stop-no-seat|1280x800|Choosing|#2',
  'stop-countdown|640x360|Building in|#2',
  'stop-countdown|640x360|5|#2',
  'stop-countdown|640x360|5|#3',
  'stop-countdown|844x390|Building in|#2',
  'stop-countdown|844x390|5|#2',
  'stop-countdown|844x390|5|#3',
  'stop-countdown|1280x800|5 to go|#2',
  'stop-countdown|1280x800|2|#2',
  'stop-countdown|1280x800|5 to go|#3',
  'stop-countdown|1280x800|0|#2',
  'stop-countdown|1280x800|2|#3',
  'stop-countdown|1280x800|5 to go|#4',
  'stop-countdown|1280x800|0|#3',
  'stop-countdown|1280x800|Building in|#2',
  'stop-countdown|1280x800|5|#2',
  'stop-countdown|1280x800|5|#3',
  'stop-countdown|1280x800|5|#4',
  'stop-countdown|1920x1080|Building in|#2',
  'stop-countdown|1920x1080|5|#2',
  'stop-countdown|1920x1080|5|#3',
  'stop-token-tap|1280x800|0|#2',
  'stop-token-tap|1280x800|Choosing|#2',
  'stop-token-tap|1280x800|2|#2',
  'stop-token-tap|1280x800|5 to go|#2',
  'stop-token-tap|1280x800|0|#3',
  'stop-token-tap|1280x800|Choosing|#3',
  'stop-token-tap|1280x800|2|#3',
  'stop-token-tap|1280x800|5 to go|#3',
  'stop-token-tap|1280x800|0|#4',
  'stop-token-tap|1280x800|Choosing|#4',
  'stop-token-tap|1280x800|30|#2',
  'stop-token-tap|1920x1080|0|#2',
  'stop-token-tap|1920x1080|Choosing|#2',
  'stop-gate-tap|1280x800|0|#2',
  'stop-gate-tap|1280x800|Choosing|#2',
  'stop-gate-tap|1280x800|2|#2',
  'stop-gate-tap|1280x800|5 to go|#2',
  'stop-gate-tap|1280x800|0|#3',
  'stop-gate-tap|1280x800|Choosing|#3',
  'stop-gate-tap|1280x800|2|#3',
  'stop-gate-tap|1280x800|5 to go|#3',
  'stop-gate-tap|1280x800|0|#4',
  'stop-gate-tap|1280x800|Choosing|#4',
  'stop-gate-tap|1280x800|30|#2',
  'stop-gate-tap|1920x1080|0|#2',
  'stop-gate-tap|1920x1080|Choosing|#2',
  'stop-last-round-banner|1280x800|5 to go|#2',
  'stop-last-round-banner|1280x800|Choosing|#2',
  'stop-last-round-banner|1280x800|2|#2',
  'stop-last-round-banner|1280x800|5 to go|#3',
  'stop-last-round-banner|1280x800|20|#2',
  'stop-last-round-banner|1280x800|Choosing|#3',
  'stop-last-round-banner|1280x800|2|#3',
  'stop-last-round-banner|1280x800|5 to go|#4',
  'stop-last-round-banner|1280x800|20|#3',
  'stop-last-round-banner|1280x800|Choosing|#4',
  'stop-last-round-banner|1280x800|30|#2',
  'stop-last-round-banner|1920x1080|5 to go|#2',
  'stop-last-round-banner|1920x1080|Choosing|#2',
  'stop-banner-gate-pick|1280x800|5 to go|#2',
  'stop-banner-gate-pick|1280x800|Choosing|#2',
  'stop-banner-gate-pick|1280x800|3|#2',
  'stop-banner-gate-pick|1280x800|5 to go|#3',
  'stop-banner-gate-pick|1280x800|2|#2',
  'stop-banner-gate-pick|1280x800|Choosing|#3',
  'stop-banner-gate-pick|1280x800|10|#2',
  'stop-banner-gate-pick|1920x1080|5 to go|#2',
  'stop-banner-gate-pick|1920x1080|Choosing|#2',
  'reveal-gate-opened-4|640x360|5 to go|#2',
  'reveal-gate-opened-4|640x360|+2 Bolts|#2',
  'reveal-gate-opened-4|640x360|5 to go|#3',
  'reveal-gate-opened-4|640x360|1|#2',
  'reveal-gate-opened-4|640x360|5 to go|#4',
  'reveal-gate-opened-4|640x360|3|#2',
  'reveal-gate-opened-4|640x360|+2 Bolts|#3',
  'reveal-gate-opened-4|844x390|5 to go|#2',
  'reveal-gate-opened-4|844x390|+2 Bolts|#2',
  'reveal-gate-opened-4|844x390|5 to go|#3',
  'reveal-gate-opened-4|844x390|1|#2',
  'reveal-gate-opened-4|844x390|5 to go|#4',
  'reveal-gate-opened-4|844x390|3|#2',
  'reveal-gate-opened-4|844x390|+2 Bolts|#3',
  'reveal-gate-opened-4|1280x800|5 to go|#2',
  'reveal-gate-opened-4|1280x800|+2 Bolts|#2',
  'reveal-gate-closed-8|640x360|5 to go|#2',
  'reveal-gate-closed-8|640x360|+2 Bolts|#2',
  'reveal-gate-closed-8|640x360|5 to go|#3',
  'reveal-gate-closed-8|640x360|+2 Bolts|#3',
  'reveal-gate-closed-8|640x360|4|#2',
  'reveal-gate-closed-8|640x360|5 to go|#4',
  'reveal-gate-closed-8|640x360|3|#2',
  'reveal-gate-closed-8|640x360|+2 Bolts|#4',
  'reveal-gate-closed-8|640x360|4|#3',
  'reveal-gate-closed-8|640x360|5 to go|#5',
  'reveal-gate-closed-8|640x360|3|#3',
  'reveal-gate-closed-8|640x360|+2 Bolts|#5',
  'reveal-gate-closed-8|640x360|4|#4',
  'reveal-gate-closed-8|640x360|5 to go|#6',
  'reveal-gate-closed-8|640x360|3|#4',
  'reveal-gate-closed-8|640x360|+2 Bolts|#6',
  'reveal-gate-closed-8|640x360|4|#5',
  'reveal-gate-closed-8|640x360|5 to go|#7',
  'reveal-gate-closed-8|640x360|3|#5',
  'reveal-gate-closed-8|640x360|+2 Bolts|#7',
  'reveal-gate-closed-8|640x360|4|#6',
  'reveal-gate-closed-8|640x360|5 to go|#8',
  'reveal-gate-closed-8|640x360|3|#6',
  'reveal-gate-closed-8|640x360|+2 Bolts|#8',
  'reveal-gate-closed-8|844x390|5 to go|#2',
  'reveal-gate-closed-8|844x390|+2 Bolts|#2',
  'reveal-gate-closed-8|844x390|5 to go|#3',
  'reveal-gate-closed-8|844x390|+2 Bolts|#3',
  'reveal-gate-closed-8|844x390|4|#2',
  'reveal-gate-closed-8|844x390|5 to go|#4',
  'reveal-gate-closed-8|844x390|3|#2',
  'reveal-gate-closed-8|844x390|+2 Bolts|#4',
  'reveal-gate-closed-8|844x390|4|#3',
  'reveal-gate-closed-8|844x390|5 to go|#5',
  'reveal-gate-closed-8|844x390|3|#3',
  'reveal-gate-closed-8|844x390|+2 Bolts|#5',
  'reveal-gate-closed-8|844x390|4|#4',
  'reveal-gate-closed-8|844x390|5 to go|#6',
  'reveal-gate-closed-8|844x390|3|#4',
  'reveal-gate-closed-8|844x390|+2 Bolts|#6',
  'reveal-gate-closed-8|844x390|4|#5',
  'reveal-gate-closed-8|844x390|5 to go|#7',
  'reveal-gate-closed-8|844x390|3|#5',
  'reveal-gate-closed-8|844x390|+2 Bolts|#7',
  'reveal-gate-closed-8|844x390|4|#6',
  'reveal-gate-closed-8|844x390|5 to go|#8',
  'reveal-gate-closed-8|844x390|3|#6',
  'reveal-gate-closed-8|844x390|+2 Bolts|#8',
  'reveal-gate-closed-8|1280x800|5 to go|#2',
  'reveal-gate-closed-8|1280x800|+2 Bolts|#2',
  // 4b exposed: the map's canvas texts (place pills, Bolts numbers) are measured now, and what they overlap shows too.
  'home-8|1280x800|4|#5',
  'home-8|1280x800|Pepper Park',
  'home-8|1920x1080|4|#5',
  'home-8|1920x1080|Pepper Park',
  'home-last-round|1280x800|Last round: double points!|#2',
  'home-last-round|1280x800|Center Plaza',
  'home-last-round|1920x1080|Last round: double points!|#2',
  'home-last-round|1920x1080|Center Plaza',
  'stop-rail-8|1280x800|Pepper Park',
  'stop-rail-8|1920x1080|2|#6',
  'stop-rail-8|1920x1080|Pepper Park',
  'stop-countdown|1280x800|Center Plaza',
  'stop-countdown|1920x1080|Center Plaza',
  'stop-banner-gate-pick|640x360|Mia picks who gets the gate!',
  'stop-banner-gate-pick|640x360|Center Plaza',
  'stop-banner-gate-pick|844x390|Mia picks who gets the gate!',
  'stop-banner-gate-pick|844x390|Center Plaza',
  'reveal-gate-closed-8|640x360|Center Plaza',
  'reveal-gate-closed-8|844x390|Center Plaza',
  'reveal-gate-closed-8|1280x800|4|#5',
  'reveal-gate-closed-8|1280x800|Pepper Park',
  'reveal-gate-closed-8|1920x1080|4|#5',
  'reveal-gate-closed-8|1920x1080|Pepper Park',
  'final-8|1280x800|2|#7',
  'final-8|1280x800|Pepper Park',
  'final-8|1920x1080|2|#7',
  'final-8|1920x1080|Pepper Park',
  // 4b exposed, not fixable by size: the TV and tablet Center Plaza pill is 15.5 stage units (12 to 15.5 px, floor 16 and 21.6).
  'home-shuffle|1280x800|Center Plaza',
  'home-shuffle|1920x1080|Center Plaza',
  'home-picker|1280x800|Center Plaza',
  'home-picker|1920x1080|Center Plaza',
  'home-8|1280x800|Center Plaza',
  'home-8|1920x1080|Center Plaza',
  'home-final|1280x800|Center Plaza',
  'home-final|1920x1080|Center Plaza',
  'stop-rail-4|1280x800|Center Plaza',
  'stop-rail-4|1920x1080|Center Plaza',
  'stop-rail-8|1280x800|Center Plaza',
  'stop-rail-8|1920x1080|Center Plaza',
  'stop-no-seat|1280x800|Center Plaza',
  'stop-no-seat|1920x1080|Center Plaza',
  'stop-token-tap|1280x800|Center Plaza',
  'stop-token-tap|1920x1080|Center Plaza',
  'stop-gate-tap|1280x800|Center Plaza',
  'stop-gate-tap|1920x1080|Center Plaza',
  'stop-last-round-banner|1280x800|Center Plaza',
  'stop-last-round-banner|1920x1080|Center Plaza',
  'stop-banner-gate-pick|1280x800|Center Plaza',
  'stop-banner-gate-pick|1920x1080|Center Plaza',
  'reveal-gate-opened-4|1280x800|Center Plaza',
  'reveal-gate-opened-4|1920x1080|Center Plaza',
  'reveal-gate-closed-8|1280x800|Center Plaza',
  'reveal-gate-closed-8|1920x1080|Center Plaza',
  'map-strip-4|1280x800|Center Plaza',
  'map-strip-4|1920x1080|Center Plaza',
  'map-strip-8|1280x800|Center Plaza',
  'map-strip-8|1920x1080|Center Plaza',
  'final-4|1280x800|Center Plaza',
  'final-4|1920x1080|Center Plaza',
  'final-8|1280x800|Center Plaza',
  'final-8|1920x1080|Center Plaza',
};

/// The four sizes, as logical px.
const _sizes = <({Size device, String label})>[
  (device: Size(640, 360), label: '640x360'),
  (device: Size(844, 390), label: '844x390'),
  (device: Size(1280, 800), label: '1280x800'),
  (device: Size(1920, 1080), label: '1920x1080'),
];

/// The seats' names: short child-like names and one 10-letter name (the longest a nickname keeps).
const _crew = ['Mia', 'Maximilian', 'Ava', 'Leo', 'Zed', 'Kim', 'Ivy', 'Tess'];

const _startMs = 1000;
const _nightRounds = 5;
const _pastEnd = Duration(seconds: 1);
const _cityRush = NightSettings(length: NightLength.five, cityRush: true);

final _rows = <ReadabilityRow>[];

bool _isTv(Size device) => device.width >= tvMinWidth;
HostLook _lookOf(Size device) => _isTv(device) ? HostLook.tv : HostLook.menu;

/// The host seat: the TV's keyboard player on a TV, the host phone's own player on a phone.
HostSeat _seatOf(Size device) => _isTv(device) ? HostSeat.tv : HostSeat.phone;

/// A scene: mounts a screen and returns what tears it down.
typedef _Mount = Future<Future<void> Function()> Function(WidgetTester tester, Size device);

/// The screen the Bolts of seat one are funded to, as the shot tests fund it.
void _fund(CityNight night) {
  while (night.bolts('p1') < night.rules.tileCost * 2) {
    night.saveBolts('p1');
  }
}

Future<Future<void> Function()> _countdownScene(
  WidgetTester tester,
  Size device, {
  int players = 4,
  HostSeat? seat,
  void Function(CityNight night)? prepare,
  Future<void> Function(WidgetTester tester, CountdownRig rig)? then,
}) async {
  final rig = await mountCountdown(
    tester,
    device: device,
    look: _lookOf(device),
    players: players,
    host: seat ?? _seatOf(device),
    prepare: prepare ?? _fund,
    names: _crew,
  );
  if (then != null) await then(tester, rig);
  return () => rig.unmount(tester);
}

Future<void> _planBuild(WidgetTester tester, CountdownRig rig) async {
  await tester.tap(find.byKey(const Key('railBuild')), warnIfMissed: false);
  await tester.pump();
  await tester.tap(find.byKey(const Key('railBuild')), warnIfMissed: false);
  await tester.pump();
}

Offset _at(WidgetTester tester, CityCamera camera, String roadId, int index, {double lift = 0}) {
  final unit = camera.tileWidth / cityTileUnits;
  final foot = camera.at + (cityCellCentreUnits(cityRoadCells[roadId]![index]) - camera.focus) * unit;
  final up = lift == 0 ? 0.0 : math.max(30 * unit, 12.0) * lift;
  return tester.renderObject<RenderBox>(find.byType(CityMapView)).localToGlobal(foot - Offset(0, up));
}

final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

/// A scheduler the test fires by hand.
final class _Scheduler {
  final List<void Function()> fires = [];

  Timer schedule(Duration after, void Function() fire) {
    fires.add(fire);
    return _NoTimer();
  }
}

/// The roster of [seatCount] players: seat [localId] sits at the host screen (the TV keyboard, or on a phone the host's own).
List<GamePlayer> _roster(int seatCount, String localId, {required bool isTv}) => [
  for (var i = 1; i <= seatCount; i++)
    i.toString() == localId.substring(1)
        ? GamePlayer(id: 'p$i', number: i, nickname: _crew[i - 1], local: isTv, ownPlayer: !isTv)
        : nightPlayer('p$i', i, _crew[i - 1]),
];

Future<void> _pump(WidgetTester tester, Size device, List<Override> overrides) => pumpHostLook(
  tester,
  _lookOf(device),
  size: device,
  screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
  overrides: overrides,
);

/// A gate stop on the host screen as [localId] sees it ([p1] wins the placing round, so p1 sees the gate pick).
final class _StopRig {
  _StopRig(this.night, this.rounds, this.scheduler, this.clock, this.done, this.container);

  final CityNight night;
  final List<ChoiceRound> rounds;
  final _Scheduler scheduler;
  final List<int> clock;
  final Future<void> done;
  final ProviderContainer container;
}

Future<_StopRig> _mountStop(WidgetTester tester, Size device, int seatCount, String localId) async {
  final scheduler = _Scheduler();
  final clock = [_startMs];
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [InProcessListener()],
  );
  await tester.runAsync(server.start);
  addTearDown(() => tester.runAsync(server.dispose));
  final rounds = <ChoiceRound>[];
  await _pump(tester, device, [
    gamePlayersProvider.overrideWith(TestRoster.new),
    nightScheduleProvider.overrideWithValue(scheduler.schedule),
    cityStopRoundsProvider.overrideWithValue(
      StopRounds(
        nowMs: () => clock[0],
        listsChoices: (id) => true,
        roundFor: (present, setup, timing) {
          final round = ChoiceRound(
            server: server,
            players: present,
            localPlayers: {localId},
            setup: setup,
            timing: timing,
          );
          rounds.add(round);
          return round;
        },
      ),
    ),
  ]);
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster(seatCount, localId, isTv: _isTv(device)));
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, [for (var i = 1; i <= seatCount; i++) 'p$i']);
  await tester.pumpAndSettle();
  final night = container.read(cityNightProvider)!;
  night.applyRound(const StubRoundPlacing());
  final flow = NightFlowController(rounds: _nightRounds);
  addTearDown(flow.dispose);
  final done = container.read(cityStopProvider.notifier).run(night.rules.gateGame, flow);
  await tester.pump();
  return _StopRig(night, rounds, scheduler, clock, done, container);
}

Future<void> _passPick(WidgetTester tester, _StopRig rig) async {
  rig.clock[0] += (gatePickDuration + _pastEnd).inMilliseconds;
  await tester.pump(gatePickDuration + _pastEnd);
  await tester.pump();
}

/// The gate banner: the stop's gate pick is open and [localId] sees it.
Future<Future<void> Function()> _gatePickScene(
  WidgetTester tester,
  Size device, {
  int seats = 3,
  String local = 'p1',
}) async {
  final rig = await _mountStop(tester, device, seats, local);
  return () async {
    rig.container.read(partyNightProvider.notifier).end();
    await tester.pump();
    await rig.done;
  };
}

/// The stop's reveal after the gate was placed (and opened when [isOpened]) as the non-winner seat p2 sees it.
Future<Future<void> Function()> _revealScene(
  WidgetTester tester,
  Size device,
  int seats, {
  required bool isOpened,
}) async {
  final rig = await _mountStop(tester, device, seats, 'p2');
  rig.rounds.first.pick('p1', pickId: '${gateCardPrefix}p3', locked: true);
  await _passPick(tester, rig);
  if (isOpened) {
    while (rig.night.bolts('p3') < rig.night.rules.tileCost) {
      rig.night.saveBolts('p3');
    }
    rig.rounds.last.pick('p3', pickId: stopBuildId, locked: true);
  }
  await tester.pump();
  rig.rounds.last.close();
  await tester.pump();
  await tester.pump();
  return () async {
    rig.scheduler.fires.last();
    await rig.done;
    await tester.pumpAndSettle();
  };
}

/// The final scoreboard of a night with [seatCount] seats, level on the road with the first seat holding the only Bolts.
Future<Future<void> Function()> _finalScene(WidgetTester tester, Size device, int seatCount) async {
  await _pump(tester, device, [gamePlayersProvider.overrideWith(TestRoster.new)]);
  final container = appContainer(tester);
  final seats = [for (var i = 1; i <= seatCount; i++) 'p$i'];
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster(seatCount, 'p1', isTv: _isTv(device)));
  final party = container.read(partyNightProvider.notifier)..start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, seats);
  for (var round = 0; round < _nightRounds; round++) {
    party.recordRound(roundResult(points: {for (final id in seats) id: 1}));
  }
  final night = container.read(cityNightProvider)!;
  for (final id in seats) {
    night.spend(id, night.bolts(id));
    night.moveToken(id, 2);
  }
  night.saveBolts(seats[0]);
  container.read(cityNightProvider.notifier).commitStop(_nightRounds);
  await tester.pumpAndSettle();
  return () async => tester.pumpWidget(const SizedBox.shrink());
}

/// The map alone with its Bolts strip (the strip is painted on the map's canvas; the host's own screens hide it), [seatCount]
/// seats with different Bolts so the numbers differ.
Future<Future<void> Function()> _stripScene(WidgetTester tester, Size device, int seatCount) async {
  await pumpHostLook(
    tester,
    _lookOf(device),
    size: device,
    screen: Consumer(
      builder: (context, ref, _) {
        final night = ref.watch(cityNightProvider);
        return night == null
            ? const SizedBox.shrink()
            : SizedBox.expand(child: CityMapView(snapshot: citySnapshot(night)));
      },
    ),
    overrides: [gamePlayersProvider.overrideWith(TestRoster.new)],
  );
  final container = appContainer(tester);
  final seats = [for (var i = 1; i <= seatCount; i++) 'p$i'];
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster(seatCount, 'p1', isTv: _isTv(device)));
  container.read(cityNightProvider.notifier).start(_cityRush, seats);
  final night = container.read(cityNightProvider)!;
  for (var i = 0; i < seatCount; i++) {
    for (var n = 0; n < i * 3; n++) {
      night.saveBolts(seats[i]);
    }
  }
  await tester.pumpAndSettle();
  return () async => tester.pumpWidget(const SizedBox.shrink());
}

/// The night reveal screen, as night_reveal_shot_test.dart mounts it.
Future<Future<void> Function()> _nightRevealScene(WidgetTester tester, Size device) async {
  final look = ToyLook.build(palette: ToyPalette.sunny, tv: _isTv(device));
  tester.view.physicalSize = device;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        soundPlayerProvider.overrideWithValue(FakeSoundPlayer()),
        gamePlayersProvider.overrideWith(TestRoster.new),
        hostServiceProvider.overrideWithValue(FakeHostService(sampleState())),
      ],
      child: ToyStillSky(
        child: ToyLookScope(
          look: look,
          child: MaterialApp(theme: toyTheme(look), builder: hostFrameBuilder, home: const NightRevealScreen()),
        ),
      ),
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    nightPlayer('p1', 1, 'Mia'),
    nightPlayer('p2', 2, 'Leo'),
    nightPlayer('p3', 3, 'Kim'),
    nightPlayer('p4', 4, 'Alexandria'),
  ]);
  final night = container.read(partyNightProvider.notifier)..start(length: NightLength.three, awards: threeAwards);
  for (var i = 0; i < 3; i++) {
    night.recordRound(
      roundResult(
        points: const {'p1': 5, 'p2': 4, 'p3': 3, 'p4': 2},
        stats: i == 0
            ? const {
                'p1': {'carries': 3},
                'p2': {'carries': 1},
              }
            : const {},
      ),
    );
  }
  await tester.pump();
  return () async => tester.pumpWidget(const SizedBox.shrink());
}

/// The host's map home between games, after [games] whole games with every seat saving: the phone host (a local seat and
/// [phones] phones) or the TV ([phones] phones). The picker decides whether the night or the host picks the next game.
Future<Future<void> Function()> _homeScene(
  WidgetTester tester,
  Size device, {
  NightPicker picker = NightPicker.shuffle,
  int phones = 3,
  int games = 1,
}) async {
  final CityRig rig;
  if (_isTv(device)) {
    rig = await openTv(tester, phones, picker: picker, device: device, overrides: gameScreenOverrides());
  } else {
    rig = await CityRig.open(tester, remotePhones: phones, picker: picker, overrides: gameScreenOverrides());
    await mountInDevice(tester, rig.container, device);
  }
  for (var game = 1; game <= games; game++) {
    await playGame(rig, game);
    await rig.finishStop(game, picks: everyoneSaves(rig));
  }
  await tester.pump(const Duration(milliseconds: 300));
  return () async => tester.pumpWidget(const SizedBox.shrink());
}

/// The scenes, in the order of the table.
final Map<String, _Mount> _scenes = {
  'home-shuffle': (t, d) => _homeScene(t, d, phones: _isTv(d) ? 4 : 3),
  'home-picker': (t, d) => _homeScene(t, d, picker: NightPicker.host, phones: _isTv(d) ? 4 : 3),
  'home-8': (t, d) => _homeScene(t, d, phones: _isTv(d) ? 8 : 7),
  'home-last-round': (t, d) => _homeScene(t, d, phones: _isTv(d) ? 4 : 3, games: 4),
  'home-final': (t, d) => _homeScene(t, d, phones: _isTv(d) ? 4 : 3, games: 5),
  'stop-rail-4': (t, d) => _countdownScene(t, d, then: _planBuild),
  'stop-rail-8': (t, d) => _countdownScene(t, d, players: 8, then: _planBuild),
  'stop-no-seat': (t, d) => _countdownScene(t, d, seat: HostSeat.none),
  'stop-countdown': (t, d) => _countdownScene(t, d, then: (tester, rig) => rig.lockEveryone(tester)),
  'stop-token-tap': (t, d) => _countdownScene(
    t,
    d,
    prepare: (night) {
      _fund(night);
      night.build('p1', 2);
    },
    then: (tester, rig) async {
      final token = rig.container.read(cityNightProvider)!.tokenOf('p1')!;
      final camera = tester.widget<CityMapView>(find.byType(CityMapView)).camera;
      if (camera != null) await tester.tapAt(_at(tester, camera, token.roadId, token.tilePosition, lift: 1.2));
      await tester.pump();
    },
  ),
  'stop-gate-tap': (t, d) => _countdownScene(
    t,
    d,
    prepare: (night) {
      _fund(night);
      night.build('p1', 2);
      final token = night.tokenOf('p1')!;
      night.board.placeGate(Gate(roadId: token.roadId, tileIndex: night.tilesBuilt('p1'), kind: GateKind.brokenBridge));
    },
    then: (tester, rig) async {
      final gate = rig.container.read(cityNightProvider)!.board.gate!;
      final camera = tester.widget<CityMapView>(find.byType(CityMapView)).camera;
      if (camera != null) await tester.tapAt(_at(tester, camera, gate.roadId, gate.tileIndex));
      await tester.pump();
    },
  ),
  'stop-last-round-banner': (t, d) => _countdownScene(
    t,
    d,
    then: (tester, rig) async {
      final party = rig.container.read(partyNightProvider.notifier);
      for (var i = 0; i < _nightRounds - 1; i++) {
        party.recordRound(roundResult(points: {for (final id in rig.seats) id: 1}));
      }
      await tester.pump();
    },
  ),
  'stop-banner-gate-pick': (t, d) => _gatePickScene(t, d),
  'reveal-gate-opened-4': (t, d) => _revealScene(t, d, 4, isOpened: true),
  'reveal-gate-closed-8': (t, d) => _revealScene(t, d, 8, isOpened: false),
  'map-strip-4': (t, d) => _stripScene(t, d, 4),
  'map-strip-8': (t, d) => _stripScene(t, d, 8),
  'final-4': (t, d) => _finalScene(t, d, 4),
  'final-8': (t, d) => _finalScene(t, d, 8),
  'night-reveal': _nightRevealScene,
};

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  for (final MapEntry(key: scene, value: mount) in _scenes.entries) {
    for (final size in _sizes) {
      systestWidgets('$scene at ${size.label}', (tester) async {
        final finish = await mount(tester, size.device);
        await tester.pump();
        _rows.addAll(probeReadability(tester, screen: scene, size: size.label));
        await finish();
        tester.takeException();
      });
    }
  }

  test('the table: every failing row is a known failure', () {
    final failing = [
      for (final r in _rows)
        if (!r.passes) r,
    ];
    final table = readabilityTable(_rows, knownFailures, notCovered);
    writeReadabilityFile('build/readability/table.md', table);
    if (knownFailures.isEmpty) {
      writeReadabilityFile('build/readability/table-red.md', table);
      writeReadabilityFile('build/readability/failing-keys.txt', readabilityKeyLiterals(_rows));
    }
    final unlisted = [
      for (final r in failing)
        if (!knownFailures.contains(r.key)) r.key,
    ];
    writeReadabilityFile(
      'build/readability/unlisted-keys.txt',
      readabilityKeyLiterals([
        for (final r in failing)
          if (!knownFailures.contains(r.key)) r,
      ]),
    );
    writeReadabilityFile('build/readability/stale-keys.txt', staleKnownKeys(_rows, knownFailures).join('\n'));
    expect(unlisted, isEmpty, reason: '${unlisted.length} of ${_rows.length} rows fail and are not in knownFailures');
    final stale = staleKnownKeys(_rows, knownFailures);
    expect(stale, isEmpty, reason: stale.map((k) => 'remove $k').join('\n'));
  });
}
