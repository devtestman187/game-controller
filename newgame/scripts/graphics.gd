## The one place for the graphics choices: frame rate, 3D drawing size, edge smoothing and shadows. Each has a default
## per kind of device and a saved value; a user flag wins over the saved value and is never saved. Scenes call apply()
## when they enter the tree and restore() when they leave; they never set these themselves.
extends RefCounted

const Flags := preload("res://scripts/flags.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")

enum Kind { COMPUTER, MOBILE }

## The rate with "smoother motion" off, and the one used when the screen's own rate is unknown.
const BASE_FPS := 60
## The toggle is offered only above this: screens reporting 60 are often a little over or under it.
const OFFER_ABOVE_HZ := 65.0
## A reported rate outside these is not a screen that is sold, so it counts as unknown.
const MIN_SCREEN_HZ := 30.0
const MAX_SCREEN_HZ := 480.0
const MIN_SCALE := 0.5
const MSAA_MODES: Dictionary[int, Viewport.MSAA] = {
	0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}
## The side of the sun's shadow picture: sharp enough for a toy car seen from the fixed camera.
const SHADOW_SIZE_PX := 2048
const SHADOW_SETTING := "rendering/lights_and_shadows/directional_shadow/"
## The plain look. Both kinds start the same today; the table is where a kind gets its own start.
const DEFAULTS: Dictionary[Kind, Dictionary] = {
	Kind.COMPUTER: {"high_fps": false, "scale": 1.0, "msaa": 2, "shadows": true},
	Kind.MOBILE: {"high_fps": false, "scale": 1.0, "msaa": 2, "shadows": true},
}

var _file: GraphicsFile
var _screen: Callable
var _saved: Dictionary
var _flags := Flags.new()
var _viewport: Viewport = null
var _old := {}
## The frame cap from before apply_rate(), -1 when it has not been applied.
var _old_cap := -1


## screen returns the screen's refresh rate; empty means ask the display.
func _init(file: GraphicsFile = null, screen: Callable = Callable(), kind: Kind = device_kind()) -> void:
	_file = file if file != null else GraphicsFile.new()
	_screen = screen if screen.is_valid() else _display_rate
	_saved = DEFAULTS[kind].duplicate()
	_load()


static func device_kind() -> Kind:
	return Kind.MOBILE if OS.has_feature("mobile") else Kind.COMPUTER


func use_flags(flags: Flags) -> void:
	_flags = flags


## What the screen says, unchecked; -1 when it does not know.
func reported_hz() -> float:
	var hz: float = _screen.call()
	return hz


## The screen's rate, or 60 when what it says is unknown or silly.
func screen_hz() -> float:
	var hz := reported_hz()
	# Written so that NAN fails it too.
	return hz if hz >= MIN_SCREEN_HZ and hz <= MAX_SCREEN_HZ else float(BASE_FPS)


func offers_high() -> bool:
	return screen_hz() > OFFER_ABOVE_HZ


func high_fps() -> bool:
	if _flags.fps != "":
		return _flags.fps == "max"
	return _saved.high_fps


func set_high_fps(on: bool) -> void:
	_saved.high_fps = on
	_file.write(JSON.stringify(_saved))


func fps_cap() -> int:
	return roundi(screen_hz()) if high_fps() else BASE_FPS


func drawing_scale() -> float:
	return _flags.scale if _flags.given.has("--scale") else _saved.scale


func msaa() -> int:
	return _flags.msaa if _flags.given.has("--msaa") else _saved.msaa


func shadows() -> bool:
	return _flags.shadows if _flags.given.has("--shadows") else _saved.shadows


## The frame rate alone, for the start page, which every scene then inherits. Call again when the choice changes.
func apply_rate() -> void:
	if _old_cap < 0:
		_old_cap = Engine.max_fps
	Engine.max_fps = fps_cap()


func restore_rate() -> void:
	if _old_cap >= 0:
		Engine.max_fps = _old_cap
		_old_cap = -1


## Sets the viewport and the engine, keeping what was there. The frame cap works together with vsync, which stays as
## the project has it.
func apply(viewport: Viewport) -> void:
	_viewport = viewport
	_old = {"msaa": viewport.msaa_3d, "mode": viewport.scaling_3d_mode, "scale": viewport.scaling_3d_scale,
		"max_fps": Engine.max_fps}
	viewport.msaa_3d = MSAA_MODES[msaa()]
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = drawing_scale()
	Engine.max_fps = fps_cap()
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZE_PX, true)


func restore() -> void:
	if _viewport == null:
		return
	_viewport.msaa_3d = _old.msaa
	_viewport.scaling_3d_mode = _old.mode
	_viewport.scaling_3d_scale = _old.scale
	Engine.max_fps = _old.max_fps
	# The engine has no getter for the shadow picture, so it goes back to what the project sets.
	var size: int = ProjectSettings.get_setting_with_override(SHADOW_SETTING + "size")
	var half: bool = ProjectSettings.get_setting_with_override(SHADOW_SETTING + "16_bits")
	RenderingServer.directional_shadow_atlas_set_size(size, half)
	_viewport = null


static func _display_rate() -> float:
	return DisplayServer.screen_get_refresh_rate()


## A broken file, or one value of the wrong kind or out of range, keeps the default.
func _load() -> void:
	var json := JSON.new()
	if json.parse(_file.read()) != OK or not json.data is Dictionary:
		return
	var found: Dictionary = json.data
	for key: String in ["high_fps", "shadows"]:
		if found.get(key) is bool:
			_saved[key] = found[key]
	# JSON numbers are floats.
	if found.get("scale") is float:
		var scale: float = found.scale
		if scale >= MIN_SCALE and scale <= 1.0:
			_saved.scale = scale
	if found.get("msaa") is float:
		var samples: float = found.msaa
		if samples in [0.0, 2.0, 4.0]:
			_saved.msaa = int(samples)
