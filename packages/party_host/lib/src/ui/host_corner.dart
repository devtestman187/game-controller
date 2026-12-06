import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'host_frame.dart';

/// How far from the screen's right edge a host screen's header must end, in device px: the room of the two floating
/// buttons the phone app draws in its top right corner (topbar1), 8 px clear of them. Zero by default, so the TV and the
/// Windows app keep their headers as they are; the phone app overrides it. It replaces the bar height this app used to
/// give the frame (the phone has no bar over the frame any more).
final hostCornerInsetProvider = Provider<double>((ref) => 0);

/// [hostCornerInsetProvider] in the frame's own pixels, which a header is laid out in: the device px divided by the
/// frame's scale.
double hostCornerInsetIn(BuildContext context, WidgetRef ref) =>
    ref.watch(hostCornerInsetProvider) / (HostFrameInfo.maybeOf(context)?.scale ?? 1);
