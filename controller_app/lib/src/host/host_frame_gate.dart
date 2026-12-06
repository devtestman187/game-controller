import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;

/// The phone app's way into the host's frame (M16 phonehost2 wph, DESIGN
/// section 2): the host's screens are laid out in the 960x540 frame, while
/// this phone's floating corner and, over a round, its pad stay in device pixels.
///
/// The app's one `MaterialApp` draws both the pad's screens and the host's, so
/// [party.HostFrame] cannot sit above the app (s1-report.md:47-55): the pad is
/// this phone's own, drawn at its device sizes, and scaling it would move every
/// thumb target (DESIGN risk 5). It wraps `HostGames`'s navigator instead, so
/// only the host's screens are in the frame; the corner buttons and the controls
/// are above the navigator in the controller's stack and never meet it.
///
/// There is no bar over the frame any more (topbar1): the frame takes the whole
/// safe area, on a map screen and on every other screen alike, whose scale is
/// `min(W/960, H/540)` (852x393: 0.72778, the frame 1170.7x540; 640x360:
/// 0.66667, the frame 960x540). A frame header's right end leaves the room of the
/// floating corner through `hostCornerInsetProvider`, which the app sets.
class HostFrameGate extends ConsumerWidget {
  const HostFrameGate({super.key, required this.child});

  /// The host's screens, laid out in the frame and drawn scaled.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, box) {
        final room = box.biggest;
        // The insets are already claimed by the controller's SafeArea around
        // this gate, so the frame's screens must not claim them again;
        // HostFrame divides by the scale what is left.
        return room.width <= 0 || room.height <= 0
            ? const SizedBox.shrink()
            : MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(size: room, padding: EdgeInsets.zero, viewPadding: EdgeInsets.zero),
                child: party.HostFrame(child: child),
              );
      },
    );
  }
}
