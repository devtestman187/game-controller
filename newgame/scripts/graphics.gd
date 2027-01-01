## The one place for the graphics choices: frame rate, 3D drawing size, edge smoothing and shadows. Each has a default
## per kind of device and a saved value; a user flag wins over the saved value and is never saved. Scenes call apply()
## when they enter the tree and restore() when they leave, and the party's shell keep() and release(); none of them sets
## these itself.
extends RefCounted

const Flags := preload("res://scripts/flags.gd")
const TextFile := preload("res://scripts/text_file.gd")
const Gpu := preload("res://scripts/gpu.gd")
const Pacer := preload("res://scripts/pacer.gd")

enum Kind { COMPUTER, MOBILE }

const PATH := "user://graphics.json"
## The rate with "extra smooth" off, and the one used when the screen's own rate is unknown.
const BASE_FPS := 60
## The toggle is offered only above this: screens reporting 60 are often a little over or under it.
const OFFER_ABOVE_HZ := 65.0
## A reported rate outside these is not a screen that is sold, so it counts as unknown.
const MIN_SCREEN_HZ := 30.0
const MAX_SCREEN_HZ := 480.0
const MIN_SCALE := 0.5
## The share of the screen's size MetalFX Spatial draws from: about two thirds, under half the pixels.
const UPSCALE_FROM := 0.67
const MSAA_MODES: Dictionary[int, Viewport.MSAA] = {
	0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}
## The side of the sun's shadow picture: sharp enough for a toy car seen from the fixed camera.
const SHADOW_SIZE_PX := 2048
const SHADOW_SETTING := "rendering/lights_and_shadows/directional_shadow/"
## Pictures a second of a phone left alone on the title.
const SAVING_FPS := 30
## The plain look. Both kinds start the same today; the table is where a kind gets its own start.
const DEFAULTS: Dictionary[Kind, Dictionary] = {
	Kind.COMPUTER: {"high_fps": false, "scale": 1.0, "msaa": 2, "shadows": true, "metalfx": false},
	Kind.MOBILE: {"high_fps": false, "scale": 1.0, "msaa": 2, "shadows": true, "metalfx": false},
}

var _file: TextFile
var _gpu: Gpu
var _pacer: Pacer
var _screen: Callable
var _saved: Dictionary
var _flags := Flags.new()
## The screen of the last apply(), and its picture and the rate from before it; null unless applied.
var _viewport: Viewport = null
var _old_picture: Picture
var _old_rate: Rate
## The rate from before apply_rate(), null when it has not been applied.
var _first_rate: Rate = null
## The rate from before save_battery(); null while nothing is saved.
var _awake: Rate = null
## The screen the party has claimed (keep()), and what its picture was before; null unless claimed.
var _kept: Viewport = null
var _kept_picture: Picture


## How a screen draws in 3D.
class Picture:
	var samples: Viewport.MSAA
	var mode: Viewport.Scaling3DMode
	var scale: float

	static func of(viewport: Viewport) -> Picture:
		var out := Picture.new()
		out.samples = viewport.msaa_3d
		out.mode = viewport.scaling_3d_mode
		out.scale = viewport.scaling_3d_scale
		return out


## The engine's frame cap, and what is asked of a pacing host.
class Rate:
	var max_fps := Engine.max_fps
	var wish: String

	func _init(pacer: Pacer) -> void:
		wish = pacer.wish()


## screen returns the screen's refresh rate; empty means ask the display.
func _init(file: TextFile = null, screen: Callable = Callable(), kind: Kind = device_kind(),
		gpu: Gpu = null, pacer: Pacer = null) -> void:
	_gpu = gpu if gpu != null else Gpu.new()
	_pacer = pacer if pacer != null else Pacer.new()
	_file = file if file != null else TextFile.new(PATH)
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


## 0 is Godot's "no limit": vsync paces the frames at the screen's own rate, and a software cap beside vsync can drop
## pictures. Only a screen known to be faster than the offer line is held to 60 with the choice off (or --fps=60).
func fps_cap() -> int:
	if high_fps():
		return 0
	return BASE_FPS if offers_high() else 0


## MetalFX Spatial needs the Metal driver, a renderer with a rendering device, and the chip's own support.
func offers_upscale() -> bool:
	return _gpu.driver() == "metal" and _gpu.method() != "gl_compatibility" and _gpu.has_metalfx_spatial()


## What the three questions above answer, for the speed test's line and end panel: they show on a device that hides
## the toggle which one it fails.
func metalfx_fields() -> Dictionary:
	return {"metalfx_driver": _gpu.driver(), "metalfx_method": _gpu.method(),
		"metalfx_feature": int(_gpu.has_metalfx_spatial())}


func metalfx_words() -> String:
	# Driver, method, feature. Short: with the words spelled out the row ran off a 1280 px screen.
	return "MetalFX: %s, %s, feature %s" % [_gpu.driver(), _gpu.method(),
		"yes" if _gpu.has_metalfx_spatial() else "no"]


## Asked for, not proven: a script cannot tell which upscaler the engine really runs.
func upscaling() -> bool:
	return _saved.metalfx and offers_upscale()


func set_upscaling(on: bool) -> void:
	_saved.metalfx = on
	_file.write(JSON.stringify(_saved))
	# The party's screen changes at once; a game reads the choice when it applies.
	if _kept != null:
		_put_saved(_kept)


## What the speed lines call the upscale choice, and what the end panel calls it.
func upscale_field() -> String:
	return "metalfx_spatial_asked" if upscaling() else "none"


func upscale_words() -> String:
	return "MetalFX Spatial (asked)" if upscaling() else "none"


## The 3D picture's size on a screen of that size; the engine drops the fraction.
func drawn_size(size: Vector2) -> Vector2i:
	return Vector2i(size * drawing_scale())


func drawing_scale() -> float:
	if _flags.given.has("--scale"):
		return _flags.scale
	return UPSCALE_FROM if upscaling() else _saved.scale


func msaa() -> int:
	return _flags.msaa if _flags.given.has("--msaa") else _saved.msaa


func shadows() -> bool:
	return _flags.shadows if _flags.given.has("--shadows") else _saved.shadows


## What was asked of a pacing host, what it set, and the engine's own cap: for the speed test's line and end panel.
func pacing_fields() -> Dictionary:
	return {"host_paces": int(_flags.host_paces), "rate_asked": _said(_pacer.wish()),
		"rate_applied": _said(_pacer.applied()), "max_fps": Engine.max_fps}


func pacing_words() -> String:
	var said := pacing_fields()
	return "host paces %s, asked %s, applied %s, max_fps %d" % ["yes" if _flags.host_paces else "no",
		said.rate_asked, said.rate_applied, said.max_fps]


## Without a pacing host nothing is asked or set, whatever the environment holds.
func _said(rate: String) -> String:
	return rate if _flags.host_paces and rate != "" else "none"


## With a pacing host the host holds the rate, and a cap of the engine's own would fight it.
func _set_rate() -> void:
	# A rate set anew ends the saving: waking then has nothing to put back over it.
	_awake = null
	if _flags.host_paces:
		_pacer.ask(str(fps_cap()))
		Engine.max_fps = 0
	else:
		Engine.max_fps = fps_cap()


func _put_rate(rate: Rate) -> void:
	Engine.max_fps = rate.max_fps
	if _flags.host_paces:
		_pacer.ask(rate.wish)


## The frame rate alone, for the start page, which every scene then inherits. Call again when the choice changes.
func apply_rate() -> void:
	if _first_rate == null:
		_first_rate = Rate.new(_pacer)
	_set_rate()


func restore_rate() -> void:
	if _first_rate != null:
		_put_rate(_first_rate)
		_first_rate = null


## Fewer pictures while nobody touches the device, and back as it was. A player who asked for extra smooth keeps it.
func save_battery(on: bool) -> void:
	if on == (_awake != null) or (on and high_fps()):
		return
	if not on:
		_put_rate(_awake)
		_awake = null
		return
	_awake = Rate.new(_pacer)
	if _flags.host_paces:
		_pacer.ask(str(SAVING_FPS))
		Engine.max_fps = 0
	else:
		Engine.max_fps = SAVING_FPS


## Sets the viewport and the engine, keeping what was there. The frame cap works together with vsync, which stays as
## the project has it. What was there is read once per viewport: a second call reads only what the first one set.
func apply(viewport: Viewport) -> void:
	if viewport != _viewport:
		restore()
		# What was there is the rate from before the saving.
		save_battery(false)
		_viewport = viewport
		_old_picture = Picture.of(viewport)
		_old_rate = Rate.new(_pacer)
	_put_saved(viewport)
	_set_rate()
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZE_PX, true)


func restore() -> void:
	if _viewport == null:
		return
	_put(_viewport, _old_picture.samples, _old_picture.mode, _old_picture.scale)
	_put_rate(_old_rate)
	# The engine has no getter for the shadow picture, so it goes back to what the project sets.
	var size: int = ProjectSettings.get_setting_with_override(SHADOW_SETTING + "size")
	var half: bool = ProjectSettings.get_setting_with_override(SHADOW_SETTING + "16_bits")
	RenderingServer.directional_shadow_atlas_set_size(size, half)
	_viewport = null


func _put_saved(viewport: Viewport) -> void:
	var mode := (Viewport.SCALING_3D_MODE_METALFX_SPATIAL if upscaling()
		else Viewport.SCALING_3D_MODE_BILINEAR)
	_put(viewport, MSAA_MODES[msaa()], mode, drawing_scale())


# The one place that writes the picture of a screen that is applied or claimed.
func _put(viewport: Viewport, samples: Viewport.MSAA, mode: Viewport.Scaling3DMode, scale: float) -> void:
	viewport.msaa_3d = samples
	viewport.scaling_3d_mode = mode
	viewport.scaling_3d_scale = scale


## The picture alone, for as long as the party has the screen: the saved smoothing and drawing size under every page,
## so that a game's apply() and restore() find them there and give them back, and the screen's buffers are not made anew
## between pages. The frame cap is apply_rate()'s.
func keep(screen_view: Viewport) -> void:
	if screen_view == _kept:
		return
	release()
	_kept = screen_view
	# Claimed while applied (from the loading screen): what was there before is what apply() read.
	var applied := screen_view == _viewport
	_kept_picture = _old_picture if applied else Picture.of(screen_view)
	_put_saved(screen_view)
	if applied:
		_old_picture = Picture.of(screen_view)


func release() -> void:
	if _kept == null:
		return
	if _kept == _viewport:
		# A game still draws there: its restore() puts back what was before both.
		_old_picture = _kept_picture
	else:
		_put(_kept, _kept_picture.samples, _kept_picture.mode, _kept_picture.scale)
	_kept = null


## A small picture of its own takes the saved smoothing.
func dress(own_view: Viewport) -> void:
	own_view.msaa_3d = MSAA_MODES[msaa()]


static func _display_rate() -> float:
	return DisplayServer.screen_get_refresh_rate()


## A broken file, or one value of the wrong kind or out of range, keeps the default.
func _load() -> void:
	var json := JSON.new()
	if json.parse(_file.read()) != OK or not json.data is Dictionary:
		return
	var found: Dictionary = json.data
	for key: String in ["high_fps", "shadows", "metalfx"]:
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
