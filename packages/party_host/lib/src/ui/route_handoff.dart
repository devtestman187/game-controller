import 'package:flutter/material.dart';

/// What a screen leaves as its route's result when it replaces itself with another route, so the code that awaited the
/// old route keeps waiting for the new one: a replace completes the old route's future, and without this the awaiting
/// start card read that as the host leaving the night (B-032).
final class RouteHandoff {
  /// A handoff with no successor yet; [replace] sets the future of the route that takes over.
  RouteHandoff();

  Future<Object?>? _next;

  /// The future of the route that took over, or null when none was given.
  Future<Object?>? get next => _next;

  /// Replaces the route [from] is in with [route] and hands the new route's future on, as the replaced route's result.
  static void replace(BuildContext from, Route<Object?> route) {
    final handoff = RouteHandoff();
    handoff._next = Navigator.of(from).pushReplacement<Object?, RouteHandoff>(route, result: handoff);
  }
}

/// Waits for [first] and for every route it was handed on to, and gives the last route's result: null when that route
/// was popped. A handoff with no future ends the wait with the handoff itself, never null, so a caller that reads null
/// as "the host left" does not drop a night it cannot tell is over.
Future<Object?> followRoute(Future<Object?> first) async {
  var result = await first;
  while (result is RouteHandoff) {
    final next = result.next;
    if (next == null) return result;
    result = await next;
  }
  return result;
}
