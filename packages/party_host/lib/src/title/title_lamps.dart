/// The lamps of the title scene's dusk (startseq T2): they light one by one, nearest the Plaza first, over about a
/// second from the clock origin, and then all stay lit.
library;

import '../city/art/city_life_lamps.dart';
import '../city/art/city_overlay_painter.dart' show cityPlazaTileIndex;

/// When the first lamp lights, in seconds, so no lamp is lit when the map appears and each one gets its flare.
const titleLampsStart = 0.1;

/// The seconds from the first lamp to the last.
const titleLampsSpan = 0.9;

/// The time from which every lamp is lit.
const titleLampsDone = titleLampsStart + titleLampsSpan;

/// Every lamp's key to the second it lights: lamps beside the tile nearest the Plaza first, a tie broken by the
/// road's order on the board, spread evenly over [titleLampsSpan].
final Map<String, double> _onset = _onsets();

Map<String, double> _onsets() {
  final spots = [...cityLampSpots()]
    ..sort((a, b) {
      final byDistance = (cityPlazaTileIndex - a.tileIndex).compareTo(cityPlazaTileIndex - b.tileIndex);
      return byDistance != 0 ? byDistance : a.roadId.compareTo(b.roadId);
    });
  return {
    for (var rank = 0; rank < spots.length; rank++)
      cityLampKey(spots[rank].roadId, spots[rank].tileIndex): titleLampsStart + titleLampsSpan * rank / spots.length,
  };
}

/// The lamp levels at title time [t] (seconds): 1 once a lamp's turn has come, 0 before.
CityLampLit titleLampLit(double t) =>
    (roadId, tileIndex) => t >= (_onset[cityLampKey(roadId, tileIndex)] ?? 0) ? 1.0 : 0.0;

/// Every lamp lit: the lamps after [titleLampsDone] and in the still frame. One function, so a map handed it twice sees
/// no change.
double titleAllLit(String roadId, int tileIndex) => 1.0;
