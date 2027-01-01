// Built and run on an iPhone. No test on a PC runs it, so a change needs a device check.
//
// Plain C entry points to the Godot engine inside the app. No Godot headers, only Foundation types.
// Every function down to godot_shim_started must be called on the main thread; called from another thread, each returns at once and does nothing
// (godot_shim_start returns -4, godot_shim_scene_event and godot_shim_started return false).
#ifndef GODOT_HOST_SHIM_H
#define GODOT_HOST_SHIM_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Starts the engine once. 0 = started. A later call returns the first call's result, except after -2: then only the
/// attach step is retried (the engine is never started twice).
/// Negative: -1 engine classes missing, -2 no window to put the view in yet (retry later), -4 not the main thread.
/// A positive value is the engine's own failure code. Never exits the app. argv is not logged.
int godot_shim_start(int argc, char *const *argv);

/// Parks the engine's view in the key window below the app's own view: visible to the engine (it keeps drawing), covered
/// by the app. Does nothing before a successful start.
void godot_shim_park(void);

/// Shows the engine's view (topmost, over the app). Moves it back from the parked place first. Does nothing before a
/// successful start.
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

/// The turn guard's state, for the run log: -1 not run yet, 0 the engine's orientation helper was not found, 1 it was
/// swapped for the empty one. Any thread.
int32_t godot_shim_turn_guard(void);

/// The interface orientation number of the window scene the shim shows the engine in (0 when there is no scene). Main
/// thread only; 0 from another thread.
int32_t godot_shim_screen_side(void);

// The functions below may be called from any thread.

/// Gives the shim the open run-record descriptor (negative = none). The first call with a good descriptor registers the
/// exit hook, once. Call it before godot_shim_start.
void godot_shim_set_log_fd(int fd);

/// The app's memory footprint in MB (0 when the system does not answer).
int godot_shim_footprint_mb(void);

/// The memory the app may still use in MB (0 when the system does not answer).
int godot_shim_free_mb(void);

/// Debug only, for the test kinds: 0 writes through a null pointer, 1 calls exit(3), 2 never returns. Other values do
/// nothing.
void godot_shim_test_fault(int kind);

#ifdef __cplusplus
}
#endif

#endif
