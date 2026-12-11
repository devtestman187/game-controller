part of 'map_home_lines.dart';

/// The phone's row of a map home line: the TV row at the phone floors.
extension on _Line {
  /// The phone's line, the TV row at the phone floors: rank, face, star and the tiles to go, bolt and the Bolts, then a
  /// check (locked) or an hourglass (picking). No words and no note.
  Widget _phone(BuildContext context, String id) {
    final lp = 1 / pixelRatio;
    final fontPx = _phoneFontLp * lp;
    final badge = _phoneBadgeLp * lp;
    final icon = _phoneIconLp * lp;
    final style = ToyType.frame.button.copyWith(
      color: CityPalette.ink,
      fontSize: fontPx,
      decoration: TextDecoration.none,
    );
    return DecoratedBox(
      key: Key('mapHomeLine-$id'),
      decoration: BoxDecoration(
        color: CityPalette.paper,
        border: Border.all(color: CityPalette.ink, width: math.max(4 * unit, 1)),
        borderRadius: BorderRadius.circular(_phoneLineLp / 2 * lp),
        boxShadow: [BoxShadow(color: CityPalette.shadow, offset: Offset(0, 4 * unit))],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 3 * lp),
        // The icons row, like the TV's; it may shrink to the row's width.
        child: Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: _phoneIcons(context, id, lp, style, badge, icon),
          ),
        ),
      ),
    );
  }

  Widget _phoneIcons(BuildContext context, String id, double lp, TextStyle style, double badge, double icon) {
    final locked = line.isLocked;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RankMark(rank: line.standing.rank, id: id, unit: unit, style: style, isFinal: isFinal, diameter: badge),
        SizedBox(width: 3 * lp),
        // The name is the face, as on the TV row; the face's label still says the name to screen readers.
        CityFace(seat: seat, name: line.name, size: _phoneFaceLp * lp),
        SizedBox(width: 3 * lp),
        CityStatusIcon(kind: CityStatusIconKind.star, size: icon),
        SizedBox(width: 1 * lp),
        Text('${line.standing.tilesToGo}', key: Key('mapHomeToGo-$id'), style: style, maxLines: 1),
        SizedBox(width: 2 * lp),
        CityStatusIcon(kind: CityStatusIconKind.bolt, size: icon),
        SizedBox(width: 1 * lp),
        Text('${line.standing.bolts}', key: Key('mapHomeBolts-$id'), style: style, maxLines: 1),
        SizedBox(width: 3 * lp),
        if (locked == true)
          CityStatusIcon(key: Key('mapHomeLocked-$id'), kind: CityStatusIconKind.check, size: icon)
        else if (locked == false)
          CityStatusIcon(key: Key('mapHomeChoosing-$id'), kind: CityStatusIconKind.hourglass, size: icon),
      ],
    );
  }
}
