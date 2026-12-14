import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:rally_game/rally_game.dart';

import '../host_device_monitor.dart';

/// Watches the host device while the rally runs and tells the board below it, through [RallyDetailScope], to draw the
/// low detail when the device is hot, in low-power mode or nearly flat ([rallyHostStrained]). It goes back to the full
/// look only after [rallyCalmDuration] of calm, so the look never flickers.
///
/// With [enabled] false (a tablet host, or a host that only watches while joined phones play) it adds nothing and the
/// board stays normal.
class RallyDetailGovernor extends StatefulWidget {
  const RallyDetailGovernor({
    super.key,
    required this.enabled,
    required this.monitor,
    required this.child,
    this.every = const Duration(seconds: 5),
  });

  final bool enabled;
  final HostDeviceMonitor monitor;
  final Widget child;

  /// How often the device is read.
  final Duration every;

  @override
  State<RallyDetailGovernor> createState() => _RallyDetailGovernorState();
}

class _RallyDetailGovernorState extends State<RallyDetailGovernor> {
  Timer? _timer;
  var _pick = const RallyDetailPick();

  /// The governor's own clock: the time its readings have spanned, counted in [RallyDetailGovernor.every] steps.
  var _now = Duration.zero;
  var _disposed = false;

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _begin();
  }

  void _readNow() => unawaited(_read());

  @override
  void didUpdateWidget(RallyDetailGovernor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && _timer == null) {
      _begin();
    } else if (!widget.enabled && _timer != null) {
      _timer!.cancel();
      _timer = null;
      _pick = const RallyDetailPick();
    }
  }

  void _begin() {
    _readNow();
    _timer = Timer.periodic(widget.every, (_) {
      _now += widget.every;
      _readNow();
    });
  }

  Future<void> _read() async {
    final at = _now;
    final sample = await widget.monitor.sample();
    if (_disposed || !mounted || !widget.enabled || sample == null) return;
    final strained = rallyHostStrained(
      battery: sample.battery,
      charging: sample.charging,
      thermal: sample.thermal,
      lowPower: sample.lowPower,
    );
    final next = rallyPickDetail(_pick, strained: strained, now: at);
    if (next.detail != _pick.detail) {
      setState(() => _pick = next);
    } else {
      _pick = next;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RallyDetailScope(detail: _pick.detail, child: widget.child);
}
