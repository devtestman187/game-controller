import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Whether the halves pad (the wind-up rally's steering, [PadMode.halves]) is split onto the two sides of a landscape
/// screen: on while this phone draws the game it hosts, which is its own race view between the pads. A joined phone shows
/// no race view and keeps both halves side by side; a tablet shows the whole board and keeps them too. Where it is on, the
/// pad and the rects the game keeps clear of ([leftPadRects], [rightPadRects]) both follow it, and only a halves pad on a
/// landscape screen changes.
final splitHalvesProvider = Provider<bool>((ref) => ref.watch(gameShownProvider) && !ref.watch(isTabletProvider));
