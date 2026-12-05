import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

/// The key of the arrow [ScrollMoreHint] shows while its list runs on below the visible part.
const scrollMoreHintKey = Key('nightSetupMore');

/// How big the arrow's disc is, in frame px.
const scrollMoreHintDiscPx = 48.0;

/// A "more below" arrow over the bottom of a scrolling [child] (the night setup list at TV size, where the list is
/// more than twice the room it has): shown while the list has more to scroll to, gone at its end. It is drawn over
/// the list, ignores touches and keys, and needs no controller: the list's own scroll notifications say when it runs
/// on.
class ScrollMoreHint extends StatefulWidget {
  const ScrollMoreHint({super.key, required this.child});

  /// The scrolling list the arrow hints at.
  final Widget child;

  @override
  State<ScrollMoreHint> createState() => _ScrollMoreHintState();
}

class _ScrollMoreHintState extends State<ScrollMoreHint> {
  bool _hasMore = false;

  /// Takes what the list's metrics say: more below when there is any extent left after the viewport.
  bool _read(ScrollMetrics metrics) {
    final hasMore = metrics.extentAfter > 1;
    if (hasMore != _hasMore) setState(() => _hasMore = hasMore);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) => _read(notification.metrics),
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) => _read(notification.metrics),
        child: Stack(
          children: [
            widget.child,
            if (_hasMore)
              Positioned(
                left: 0,
                right: 0,
                bottom: ToySizes.space8,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: Center(
                      child: Container(
                        key: scrollMoreHintKey,
                        width: scrollMoreHintDiscPx,
                        height: scrollMoreHintDiscPx,
                        decoration: BoxDecoration(
                          color: look.colors.paper,
                          shape: BoxShape.circle,
                          border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
                        ),
                        child: Icon(Icons.keyboard_arrow_down, color: look.colors.ink, size: ToySizes.space32),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
