// NOT COMPILED: written on a PC with no Swift or Xcode.
//
// Plain C entry points to the Godot engine inside the app. No Godot headers, only Foundation types.
// EVERY function must be called on the main thread; called from another thread, each returns at once and does nothing
// (godot_shim_start returns -4, godot_shim_scene_event and godot_shim_started return false).
#ifndef GODOT_HOST_SHIM_H
#define GODOT_HOST_SHIM_H

#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Starts the engine once. 0 = started. A later call returns the first call's result, except after -2: then only the
/// attach step is retried (the engine is never started twice).
/// Negative: -1 engine classes missing, -2 no window to put the view in yet (retry later), -4 not the main thread.
/// A positive value is the engine's own failure code. Never exits the app. argv is not logged.
int godot_shim_start(int argc, char *const *argv);

/// Shows the engine's view (topmost). Does nothing before a successful start.
void godot_shim_show(void);

/// Hides the engine's view (it stays in the view tree). Does nothing before a successful start.
void godot_shim_hide(void);

/// Sets the engine's frame rate; 0 = back to the view's own rate. Does nothing before a successful start or when the
/// view has no such setting.
void godot_shim_set_frame_rate(int fps);

/// Forwards a scene event to the engine: 0 didActivate, 1 willResignActive, 2 willEnterForeground,
/// 3 didEnterBackground. False when the engine has no such selector, or before start.
bool godot_shim_scene_event(int kind);

/// True after a successful godot_shim_start.
bool godot_shim_started(void);

#ifdef __cplusplus
}
#endif

#endif
