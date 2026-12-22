## Whether the screen is a phone, which is zoomed to the puzzle (shape_fit.gd), or a tablet, TV or PC. Today's app
## calls a screen a tablet when its shorter side is at least 600 dp; a TV is known by its system feature.
extends RefCounted

const Same := preload("res://scripts/shape/shape_device.gd")
const TABLET_SHORT_SIDE_DP := 600.0
## A dp is this many to the inch.
const DP_PER_INCH := 160.0
const TV_FEATURE := "android.software.leanback"


## size_px and dpi: the whole screen's, as DisplayServer gives them.
static func is_phone(size_px: Vector2, dpi: int, mobile: bool, tv: bool) -> bool:
	if not mobile or tv or dpi <= 0:
		return false
	return minf(size_px.x, size_px.y) * DP_PER_INCH / dpi < TABLET_SHORT_SIDE_DP


static func here() -> bool:
	return Same.is_phone(Vector2(DisplayServer.screen_get_size()), DisplayServer.screen_get_dpi(),
		OS.has_feature("mobile"), _is_tv())


## A TV's picture is under 600 dp high too. Only Android has TVs here.
static func _is_tv() -> bool:
	if not Engine.has_singleton("AndroidRuntime"):
		return false
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var context: Object = runtime.call("getApplicationContext")
	var packages: Object = context.call("getPackageManager")
	return bool(packages.call("hasSystemFeature", TV_FEATURE))
