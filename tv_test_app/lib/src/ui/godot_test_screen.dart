import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart';

import '../godot_test.dart';
import '../swap_probe.dart';

/// The Godot test (only in a build made with GODOT_TEST): two buttons start the
/// Godot pack in its own process, with the Compatibility or the Mobile
/// renderer. When Godot ends, this screen is as it was, and says how long the
/// run took.
class GodotTestScreen extends ConsumerStatefulWidget {
  const GodotTestScreen({super.key});

  @override
  ConsumerState<GodotTestScreen> createState() => _GodotTestScreenState();
}

class _GodotTestScreenState extends ConsumerState<GodotTestScreen> {
  late final GodotTestChannel _channel = ref.read(godotTestChannelProvider);
  String _status = 'Pick a renderer to start Godot.';
  int _launches = 0;

  @override
  void initState() {
    super.initState();
    _channel.listen((ms) {
      if (!mounted) return;
      setState(() => _status = 'Back from Godot after $ms ms. Launches: $_launches');
    });
  }

  @override
  void dispose() {
    _channel.stopListening();
    super.dispose();
  }

  Future<void> _launch(String renderer) async {
    final answer = await _channel.launch(renderer);
    if (!mounted) return;
    if (answer == godotNotAvailable) {
      setState(() => _status = 'Godot is not available in this build.');
      return;
    }
    setState(() {
      _launches++;
      _status = 'Godot is running.';
    });
  }

  bool _probing = false;

  // Step 0 of the Godot TV host plan: about 13 minutes of swaps, logged as
  // KEEPALIVE lines (see swap_probe.dart).
  Future<void> _swapProbe() async {
    if (_probing) return;
    _probing = true;
    setState(() => _status = 'Swap probe running (about 13 minutes).');
    await SwapProbe(native: _channel, nowMs: () => DateTime.now().millisecondsSinceEpoch).run();
    _probing = false;
    if (!mounted) return;
    setState(() => _status = 'Swap probe done.');
  }

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: Scaffold(
        appBar: AppBar(title: const Text('Godot test')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(ToySizes.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    HostButton(
                      label: 'Compatibility',
                      icon: Icons.play_arrow,
                      autofocus: true,
                      onPressed: () => _launch('compatibility'),
                    ),
                    const SizedBox(width: ToySizes.space8),
                    HostButton(label: 'Mobile', icon: Icons.play_arrow, onPressed: () => _launch('mobile')),
                    const SizedBox(width: ToySizes.space8),
                    HostButton(label: 'Swap probe', icon: Icons.swap_horiz, onPressed: _swapProbe),
                  ],
                ),
                const SizedBox(height: ToySizes.space16),
                Text(_status, style: look.type.body.copyWith(color: look.colors.onBackground)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
