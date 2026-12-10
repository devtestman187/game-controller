import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

/// A bolt: the look's focus yellow in an ink outline, [size] frame px tall.
class OpeningBolt extends StatelessWidget {
  const OpeningBolt({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return SizedBox(
      width: size + 6,
      height: size + 6,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.bolt_rounded, size: size + 6, color: look.colors.ink),
          Icon(Icons.bolt_rounded, size: size, color: look.colors.focus),
        ],
      ),
    );
  }
}
