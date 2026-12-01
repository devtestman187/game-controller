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
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        named,
        Text(
          subtitle,
          key: keys?.subtitle,
          style: ToyType.frameSmall.copyWith(color: colors.inkSoft, height: 1),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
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
