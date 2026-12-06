import 'package:flutter/widgets.dart';

import 'host_frame.dart';

/// Lays [child] out in device pixels inside the host's frame, which draws at a scale (0.63 on a phone). A map screen
/// carries thumb-sized targets (the rail, the buttons, the cards), and those are dp, so they must not shrink with the
/// frame: the child gets the room the frame covers on the device, drawn back up by the scale. Below it the frame is
/// said to be at scale 1, so what reads [HostFrameInfo] there (the host menu, the map's pixel ratio) sizes in device
/// pixels too. Outside a frame, or at scale 1, [child] is returned as it is.
class DevicePixels extends StatelessWidget {
  const DevicePixels({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final info = HostFrameInfo.maybeOf(context);
    final scale = info?.scale ?? 1.0;
    if (info == null || scale == 1.0 || scale <= 0) return child;
    return LayoutBuilder(
      builder: (context, box) {
        final device = Size(box.maxWidth * scale, box.maxHeight * scale);
        // A FittedBox hit-tests the child at its own size, which a scale above 1 (a TV frame) makes larger than the frame.
        return FittedBox(
          fit: BoxFit.fill,
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: device.width,
            height: device.height,
            child: HostFrameInfo(scale: 1, frame: device, child: child),
          ),
        );
      },
    );
  }
}
