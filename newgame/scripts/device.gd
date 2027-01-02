## What kind of device this is. A TV is known by its system feature: Godot reports a touchscreen on every Android
## device, so that cannot tell a TV from a phone.
extends RefCounted

const TV_FEATURE := "android.software.leanback"

## Whether "Test pages" stands in the title's Settings and not on the title, where children tap it: on an iPhone and
## in the release Android apps. The test apps keep it on the title. The one place that decides it; tests replace it.
static var test_pages_in_settings: Callable = func() -> bool: return OS.get_name() == "iOS" or is_release_app()


## The activity the released phone, tablet and TV apps run the game in; the test apps' activities have other names.
const RELEASE_ACTIVITY := "com.thumbparty.godothost.GameActivity"

## Android's way into Java, or null off Android; tests replace it.
static var android_runtime: Callable = func() -> Object:
	return Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null


static func is_release_app() -> bool:
	var activity := _activity()
	return activity != null and str(activity.call("getLocalClassName")) == RELEASE_ACTIVITY


## What Back on the title does where nothing stands behind it. The release Android app goes to the background, as other
## apps do, so that the next start need not load it all again; anything else, and a refused move, calls `quit`.
static func leave(quit: Callable) -> void:
	if not is_release_app():
		quit.call()
		return
	var runtime: Object = android_runtime.call()
	var activity := _activity()
	var move := func() -> void:
		var moved: Variant = activity.call("moveTaskToBack", true)
		# On Android's UI thread here, so the engine's quit is handed back to its own.
		if moved != true:
			quit.call_deferred()
	var runnable: Object = runtime.call("createRunnableFromGodotCallable", move)
	if runnable == null:
		quit.call()
		return
	activity.call("runOnUiThread", runnable)


static func _activity() -> Object:
	var runtime: Object = android_runtime.call()
	return null if runtime == null else runtime.call("getActivity")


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
