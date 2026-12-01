part of 'score_row.dart';

/// The row's left side, split out of [ScoreRow] to keep that file under its size limit: the name column
/// and the rank with the badge.
extension _ScoreRowName on ScoreRow {
  /// The name in its column, with [tag] beside it: the tag stays whole while
  /// the name ellipsises, so a marked row always says what marks it.
  Widget _name(ToyColors colors, TextStyle style) {
    final name = Text(
      row.name,
      key: keys?.name,
      style: row.subtitle == null ? style : style.copyWith(height: 1),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final tag = this.tag;
    final named = tag == null
        ? name
        : Row(
            children: [
              Flexible(child: name),
              const SizedBox(width: ToySizes.space8),
              ToyPill(label: tag, fill: colors.tray),
            ],
          );
    final subtitle = row.subtitle;
    if (subtitle == null) return named;
    return _withReason(named, subtitle, colors, style);
  }

  /// [named] with the reason under it: the reason keeps the name's left edge but not its width, so it runs on under
  /// the bar, whole on one line.
  ///
  /// The pair starts where it would centred in the row (the name does not move); the reason is then let down just
  /// far enough to start at the bar's bottom edge, so it never crosses the bar. A reason needs the winner's row
  /// ([scoreWinnerRowHeightPx]): the 52 px line has no room under its bar for it.
  Widget _withReason(Widget named, String subtitle, ToyColors colors, TextStyle nameStyle) {
    final reasonStyle = ToyType.frameSmall.copyWith(color: colors.inkSoft, height: 1);
    final nameHeight = nameStyle.fontSize ?? 0;
    final reasonHeight = reasonStyle.fontSize ?? 0;
    final rowHeight = row.isWinner ? scoreWinnerRowHeightPx : scoreRowHeightPx;
    final top = math.max(0.0, (rowHeight - nameHeight - reasonHeight) / 2);
    final barBottom = (rowHeight + scoreRowBarHeightPx) / 2;
    return SizedBox(
      height: rowHeight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: top),
          named,
          SizedBox(height: math.max(0.0, barBottom - top - nameHeight)),
          SizedBox(
            height: reasonHeight,
            child: OverflowBox(
              maxWidth: double.infinity,
              alignment: Alignment.centerLeft,
              child: Text(subtitle, key: keys?.subtitle, style: reasonStyle, maxLines: 1, softWrap: false),
            ),
          ),
        ],
      ),
    );
  }

  /// The row's start: the rank (on a podium disc when the card has one) and
  /// the player's badge, carrying [badgeMark] on its rim when the row has one.
  List<Widget> _head(ToyColors colors, TextStyle style) {
    final medal = row.medal;
    final label = '${row.rank}${row.tied ? scoreTieSuffix : ''}';
    final badge = row.number > 0 ? _badge() : null;
    return [
      SizedBox(
        width: scoreRowRankWidthPx,
        child: medal == null
            ? Text(
                label,
                key: keys?.rank,
                style: style.copyWith(color: colors.inkSoft),
                maxLines: 1,
              )
            : _MedalDisc(colour: _metal(medal, colors), label: label, style: style, labelKey: keys?.rank),
      ),
      if (badge != null) ...[badge, const SizedBox(width: ToySizes.space12)],
    ];
  }
}
