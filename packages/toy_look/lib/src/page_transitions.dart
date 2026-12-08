import 'package:flutter/material.dart';

import 'toy_background.dart';

/// The platforms' own page transitions, which [ToyPageTransitionsBuilder] keeps
/// on iOS: the Cupertino slide, so the iPhone back-swipe stays.
const _platformTransitions = PageTransitionsTheme();

/// How far a page starts small before it grows to full size (a slight scale).
const _startScale = 0.96;

/// A page transition that carries a [ToyBackground] with it (M13, docs/design/
/// look-and-sound.md section 5): every page stands on its own sky, and the
/// scaffold stays transparent.
///
/// How a page comes in: on iOS the platform's own Cupertino transition, so the
/// back-swipe stays, and a sliding page carries its own sky. On every other
/// platform (Android, Windows, Linux, macOS, Fuchsia) the page fades in over
/// the one below, sky included (a true crossfade), while its content grows from
/// a slight scale to full size; the sky stays full size. With disable-animations
/// on, the page is shown as it is, with no fade and no scale. `toyTheme` sets it
/// for every [TargetPlatform]. Dialogs and popups are not page routes, so they
/// keep the app behind them.
class ToyPageTransitionsBuilder extends PageTransitionsBuilder {
  const ToyPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return ToyBackground(
        child: _platformTransitions.buildTransitions<T>(route, context, animation, secondaryAnimation, child),
      );
    }
    return _crossfade(context, animation, child);
  }

  /// The whole page, its sky included, fades in (opacity 0 to 1) over the page
  /// below, and the content grows from [_startScale] to 1 inside its sky, along
  /// an ease-out curve, driven by the route's own animation.
  Widget _crossfade(BuildContext context, Animation<double> animation, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return ToyBackground(child: child);
    final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: eased,
      child: ToyBackground(
        child: ScaleTransition(
          scale: eased.drive(Tween<double>(begin: _startScale, end: 1)),
          child: child,
        ),
      ),
    );
  }
}
