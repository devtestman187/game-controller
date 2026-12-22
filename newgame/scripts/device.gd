## What kind of device this is. A TV is known by its system feature: Godot reports a touchscreen on every Android
## device, so that cannot tell a TV from a phone.
extends RefCounted

const TV_FEATURE := "android.software.leanback"


## Only Android has TVs here.
static func is_tv() -> bool:
	if not Engine.has_singleton("AndroidRuntime"):
		return false
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var context: Object = runtime.call("getApplicationContext")
	var packages: Object = context.call("getPackageManager")
	return bool(packages.call("hasSystemFeature", TV_FEATURE))
