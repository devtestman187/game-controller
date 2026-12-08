/// What a map character shows at a moment of the map clock (maplife M3): its face and how far it bobs.
library;

import 'dart:math' as math;

import 'package:toy_look/toy_look.dart';

/// How long a character cheers after its tile was built, in seconds.
const cityHappySeconds = 1.0;

/// How long a blink lasts and how often it comes, in seconds (as the Shape Race workers blink).
const cityBlinkSeconds = 0.15;
const cityBlinkPeriodSeconds = 3.5;

/// How far apart two seats' blinks are, in seconds: seat n's blink is shifted n steps along the period.
const cityBlinkStaggerSeconds = 0.7;

/// The bob's reach, as a share of the head's radius, and how long one bob takes, in seconds.
const cityBobShare = 0.05;
const cityBobPeriodSeconds = 2.4;

/// How far along its bob each seat starts, in radians, so a crowd does not bob as one.
const cityBobSeatPhase = 0.9;

/// A character's face and bob for one frame.
typedef CityCharacterLook = ({ToyFace face, double bob});

/// The face and bob of the character on [seat] at the map clock's [t] seconds, or [t] null when the clock is off
/// (a still smile). [bob] is a share of the head's radius, positive downward. An [absent] player's eyes are shut
/// and it does not bob; a player whose tile was built at [happySince] cheers for [cityHappySeconds]; otherwise the
/// character smiles and blinks briefly every few seconds, each seat at its own time.
CityCharacterLook cityCharacterLook({required double? t, required int seat, required bool absent, double? happySince}) {
  if (absent) return (face: ToyFace.oops, bob: 0);
  if (t == null) return (face: ToyFace.smile, bob: 0);
  final bob = math.sin(2 * math.pi * t / cityBobPeriodSeconds + seat * cityBobSeatPhase) * cityBobShare;
  if (happySince != null && t >= happySince && t - happySince < cityHappySeconds) {
    return (face: ToyFace.happy, bob: bob);
  }
  final shifted = (t + seat * cityBlinkStaggerSeconds) % cityBlinkPeriodSeconds;
  return (face: shifted < cityBlinkSeconds ? ToyFace.blink : ToyFace.smile, bob: bob);
}
