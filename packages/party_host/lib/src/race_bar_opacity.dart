import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How much of the Rally race bar's paper shows on this phone, 0.6 to 1 (race bar S3b). The phone app overrides it at its
/// root scope from its setting, as it does [prefsProvider]; party_host never imports the app. A host with no override (a
/// TV, a test) draws the bar fully opaque.
final raceBarOpacityProvider = Provider<double>((ref) => 1.0);
