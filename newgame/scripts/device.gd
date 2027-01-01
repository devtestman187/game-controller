## What kind of device this is. A TV is known by its system feature: Godot reports a touchscreen on every Android
## device, so that cannot tell a TV from a phone.
extends RefCounted

const TV_FEATURE := "android.software.leanback"

## Whether "Test pages" stands in the title's Settings and not on the title, where children tap it: on an iPhone. TV
## and tablet test apps keep it on the title. The one place that decides it; tests replace it.
static var test_pages_in_settings: Callable = func() -> bool: return OS.get_name() == "iOS"


## A TV remote or pad's OK can arrive as joypad button A.
static func add_remote_ok() -> void:
	var ok := InputEventJoypadButton.new()
	ok.button_index = JOY_BUTTON_A
	ok.device = -1
	if not InputMap.action_has_event("ui_accept", ok):
		InputMap.action_add_event("ui_accept", ok)


## Only Android has TVs here.
static func is_tv() -> bool:
	if not Engine.has_singleton("AndroidRuntime"):
		return false
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var context: Object = runtime.call("getApplicationContext")
	var packages: Object = context.call("getPackageManager")
	return bool(packages.call("hasSystemFeature", TV_FEATURE))
