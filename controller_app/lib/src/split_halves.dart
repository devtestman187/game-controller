import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Whether the halves pad (the wind-up rally's steering, [PadMode.halves]) is split onto the two sides of a landscape
/// screen: on while this phone shows a game, its own or the one the host sends it ([showsGameProvider]), so the race is the
/// column between the pads on a host phone and a joined phone alike. A tablet shows the whole board and keeps both halves
/// side by side. Where it is on, the pad and the rects the game keeps clear of ([leftPadRects], [rightPadRects]) both follow
/// it, and only a halves pad on a landscape screen changes.
///
/// A joined phone's finished round keeps its last frame under the results card ([viewResultProvider]); that is the end of
/// the game, so the split is off while the card shows.
final splitHalvesProvider = Provider<bool>(
  (ref) => ref.watch(showsGameProvider) && !ref.watch(isTabletProvider) && ref.watch(viewResultProvider) == null,
);
