import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../text/host_text.dart';
import 'host_corner.dart';
import 'host_focus_ring.dart';

/// The frame's header, in frame px (DESIGN section 1, rule 5): the screen's
/// title on the left and its round or state chip on the right, the same on
/// every screen, so the chip's place never moves.
const hostFrameHeaderHeightPx = 64.0;

/// The frame's footer, in frame px (DESIGN section 1, rule 5): the way-on
/// button(s) at the right end, always on screen, never inside a scrollable.
const hostFrameFooterHeightPx = 84.0;

/// The room a frame screen keeps from the frame's edges, in frame px (DESIGN
/// section 1, rule 4): a card fills the stage minus this gutter.
const hostFrameGutterPx = 24.0;

/// How far the footer's band stands from the frame's sides and bottom, in
/// frame px (B-034): the band is a rounded card like the rest of the look, so
/// its ink outline wraps every side and stays off the frame's edges, where the
/// bottom line would be cut off by the screen's own edge.
const hostFrameFooterInsetPx = 8.0;

/// A host screen drawn in the frame (M16 phonehost1 S2, DESIGN section 1,
/// rule 5): a [hostFrameHeaderHeightPx] header, the body that takes the rest,
/// and a [hostFrameFooterHeightPx] footer.
///
/// The body is the screen's only [Expanded] region, so it is the only part
/// that flexes when the frame is taller than 16:9 (a tablet's 180 px of extra
/// height, a laptop's 60), and the only part that may hold a list. The footer
/// is a plain child of the column: whatever the body does, the way-on buttons
/// stay at the bottom of the frame, where a thumb reaches them.
///
/// The design draws no host screen per device (rule 1): [title], the header's
/// [trailing] chip, the body and the footer's buttons are all the screen needs
/// to say, and the frame's scale makes them fit every one.
///
/// The footer sits on the look's paper, in a rounded ink outline like the
/// look's cards (the look's "footer bar", M16 phonehost2 S3; B-034): the
/// way-on buttons stand on a band of their own rather than on the sky, so they
/// read as the screen's end wherever the body stops. The header shows the
/// phone's or remote's way back — a back
/// arrow that pops the route — only while there is a route to go back to, as
/// the title bar's arrow always did (m12 bug 1107f rule C).
///
/// The column is in a [SafeArea], so this scaffold claims the device's insets
/// once for every screen (a notched phone's top strip, a home bar's bottom):
/// the header starts under the notch and the footer stops above the home bar,
/// the 64 and 84 px are the room the content has, and the insets add room
/// outside them ([HostFrame] divides them by the scale, so they cover the same
/// strip of the screen). Without one the insets are zero and nothing changes.
class HostFrameScreen extends StatelessWidget {
  const HostFrameScreen({
    super.key,
    required this.title,
    this.afterTitle,
    this.trailing,
    required this.body,
    this.footer = const [],
    this.footerStart,
    this.isFullBleed = false,
    this.background,
    this.headerInk,
  });

  /// The ink of the header's title and back arrow, or null for the look's ink on the background. A screen whose
  /// [background] is dark under the header (the lobby's map) sets a light one.
  final Color? headerInk;

  /// A layer drawn over the whole screen under the header, body and footer (the lobby's map), or null for none.
  final Widget? background;

  /// The screen's title, at the header's left in the frame's title type.
  final String title;

  /// A small widget right after the title (the start card's code pill), or null for none. The title then takes only the
  /// room its letters need, and the chip at the right end stays where it was.
  final Widget? afterTitle;

  /// The chip at the header's right end (a `RoundSegment`, a status pill), or
  /// null for a screen with nothing to say there.
  final Widget? trailing;

  /// The screen's content, under the header and above the footer: the only
  /// region that flexes, and the only one that may scroll.
  final Widget body;

  /// The way-on button(s) at the footer's right end, in the order they show.
  /// They are never in a scrollable, so they are always on screen.
  final List<Widget> footer;

  /// A button at the footer band's left edge, on the far side from [footer]
  /// (a night's End night), or null for none. It shares the band's width with
  /// the buttons, each side flexing, so neither can overflow the other.
  final Widget? footerStart;

  /// Whether the body is a map screen, which takes the whole frame: no header, gutter or footer are drawn (map-home).
  final bool isFullBleed;

  @override
  Widget build(BuildContext context) {
    // A full-bleed body keeps its place in the tree (and so its state): the header, gutter, footer and insets go to zero.
    final full = isFullBleed;
    final background = this.background;
    final content = SafeArea(
      top: !full,
      bottom: !full,
      left: !full,
      right: !full,
      child: Column(
        children: [
          SizedBox(
            key: const Key('hostFrameHeader'),
            height: full ? 0 : hostFrameHeaderHeightPx,
            child: full ? null : _FrameHeader(title: title, afterTitle: afterTitle, trailing: trailing, ink: headerInk),
          ),
          Expanded(
            key: const Key('hostFrameBody'),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: full ? 0 : hostFrameGutterPx),
              child: body,
            ),
          ),
          SizedBox(
            key: const Key('hostFrameFooter'),
            height: full ? 0 : hostFrameFooterHeightPx,
            child: full ? null : _FrameFooter(buttons: footer, start: footerStart),
          ),
        ],
      ),
    );
    // A background is the screen's bottom layer, under the header, the body and the footer, over the whole screen.
    return Scaffold(
      body: background == null ? content : Stack(fit: StackFit.expand, children: [background, content]),
    );
  }
}

/// The header's one row (DESIGN section 1, rule 5): the way back, the title on
/// the left in the frame's title type on the background, and the screen's chip
/// at the right end. A title too long for the room the arrow and the chip leave
/// is ellipsised, so a long screen name never pushes either off the frame.
///
/// The row keeps the title bar's key, so a finder that looked for the old
/// title bar's row finds this one on a screen the frame now draws.
class _FrameHeader extends ConsumerWidget {
  const _FrameHeader({required this.title, this.afterTitle, this.trailing, this.ink});

  final Color? ink;
  final String title;
  final Widget? afterTitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ToyLookScope.of(context).colors;
    final trailing = this.trailing;
    final afterTitle = this.afterTitle;
    final inkColor = ink ?? colors.onBackground;
    final titleText = Text(
      title,
      style: ToyType.frame.title.copyWith(color: inkColor),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    // The phone's floating buttons stand over the header's right end: the chip ends before them (topbar1).
    final right = math.max(hostFrameGutterPx, hostCornerInsetIn(context, ref));
    return Padding(
      padding: EdgeInsets.fromLTRB(hostFrameGutterPx, 0, right, 0),
      child: Row(
        key: const Key('hostTitleBar'),
        children: [
          if (Navigator.of(context).canPop()) ...[
            _FrameBackButton(color: inkColor),
            const SizedBox(width: ToySizes.space8),
          ],
          // With a widget after the title it stands right against the title's end, and the room is left after it.
          Expanded(
            child: afterTitle == null
                ? titleText
                : Row(
                    children: [
                      Flexible(child: titleText),
                      const SizedBox(width: ToySizes.space8),
                      afterTitle,
                    ],
                  ),
          ),
          if (trailing != null) ...[const SizedBox(width: ToySizes.space16), trailing],
        ],
      ),
    );
  }
}

/// The way back out of a screen the frame draws, at the header's left end: the
/// title bar's arrow (key `hostTitleBarBack`, m12 bug 1107f rule C) in the
/// look's ink on the background, with the host's focus ring around it, popping
/// the route it is in.
class _FrameBackButton extends StatelessWidget {
  const _FrameBackButton({required this.color});

  /// The arrow's colour: the look's ink on the frame's background.
  final Color color;

  @override
  Widget build(BuildContext context) => HostFocusRing(
    child: IconButton(
      key: const Key('hostTitleBarBack'),
      tooltip: HostText.back,
      color: color,
      icon: const Icon(Icons.arrow_back),
      onPressed: () => Navigator.of(context).maybePop(),
    ),
  );
}

/// The footer's one row on the look's paper band (key `hostFrameFooterBand`):
/// a card of paper with an ink outline all round it, holding the screen's
/// buttons at the right end, in the order given, with the look's room between
/// them.
///
/// The band is what makes the footer read as the screen's end (DESIGN section
/// 1, rule 5: "the footer bar"): the body's sky stops at its top line, and the
/// way-on buttons stand on paper wherever the body ends. It is drawn as the
/// look's other cards are, [Border.all] in ink at [ToySizes.cardCorner], so the
/// footer is outlined like everything else on the screen (B-034), and it keeps
/// [hostFrameFooterInsetPx] from the frame's sides and bottom so that outline
/// shows on every side instead of being cut off by the frame's edge. The
/// footer's total stays [hostFrameFooterHeightPx]: the inset comes out of the
/// band, not out of the footer.
///
/// Each button is [Flexible], so two buttons that together want more room than
/// the frame has give room to each other instead of overflowing it: a button's
/// label is ellipsised, which the look's [ToyButton] already does.
///
/// The outline's width is padding above the row and the same below it, and the
/// row is centred in what is left: a 64 px button has 6 frame px of the band
/// above it and 6 below, with the TV look's 4 px outline and 2 px of slack.
/// The side padding gives back the inset ([hostFrameGutterPx] less
/// [hostFrameFooterInsetPx]), so the buttons end at the stage's edge as the
/// body does.
class _FrameFooter extends StatelessWidget {
  const _FrameFooter({required this.buttons, this.start});

  final List<Widget> buttons;

  /// A button at the band's left edge, far from [buttons] (End night), or null.
  final Widget? start;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final edge = BorderSide(color: look.colors.ink, width: look.sizes.outlineWidth);
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.end,
      mainAxisSize: start == null ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (var i = 0; i < buttons.length; i++) ...[
          if (i > 0) const SizedBox(width: ToySizes.space16),
          Flexible(child: buttons[i]),
        ],
      ],
    );
    final startButton = start;
    return Padding(
      padding: const EdgeInsets.only(
        left: hostFrameFooterInsetPx,
        right: hostFrameFooterInsetPx,
        bottom: hostFrameFooterInsetPx,
      ),
      child: DecoratedBox(
        key: const Key('hostFrameFooterBand'),
        decoration: BoxDecoration(
          color: look.colors.paper,
          border: Border.all(color: edge.color, width: edge.width),
          borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: hostFrameGutterPx - hostFrameFooterInsetPx, vertical: edge.width),
          child: startButton == null
              ? row
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: startButton),
                    Flexible(child: row),
                  ],
                ),
        ),
      ),
    );
  }
}
