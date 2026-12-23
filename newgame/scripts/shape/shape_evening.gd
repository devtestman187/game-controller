## The evening of the ending: dusk falls while the model grows, holds while the fireworks burst, then day comes back.
## It changes only the sun, the sky light and the background it is given, from whatever they are now, and puts exactly
## those values back: at the end, after a skip and with restore(). Everything follows from the time the caller gives.
extends RefCounted

const Light := preload("res://scripts/speed_view.gd")

## Full dusk before the first burst opens (2.1 s); day again as the ending ends (6 s). The golden burst's hanging
## trails still fall while the day comes back, as in the sketch the owner picked. The last burst's flare is over at
## 4.34 s, so the dawn can't begin sooner.
const DUSK_AT_S := 0.1
const DUSK_S := 1.98
const DAWN_AT_S := 4.35
const DAWN_S := 1.65
## The way back after a skip, as long as the dawn: a shorter one changes the picture by more than 5 percent of its
## day brightness within 0.1 s.
const BACK_S := 1.65
## How much a fall or rise leans to its start: a little quicker than even at first and slower at the end, where the
## light picture changes most for each step of dark. 0.044 to 0.046 keeps the dawn under the 5 percent everywhere
## in Compatibility (the mobile renderer's reaches 5.1).
const LEAN := 0.045
## Below this the day's own values are written, not ones computed back from them.
const DAY_DARK := 1.0e-6
## The dusk's colors, the sketch's sky and sun; the sky light is bluer than the sketch's, which painted its board
## navy where this one stays cream and has only the light to turn it.
const SKY_DUSK := Color("#1d2657")
const SUN_DUSK := Color("#a9b8ff")
const AIR_DUSK := Color("#2f50f5")
## Halfway the light is a little violet, as at sunset, and not gray.
const SUNSET := Color(0.035, -0.0204, 0.1, 0.0)
## How much of the day's sun and sky light stays at full dusk.
const SUN_KEPT := 0.08
const AIR_KEPT := 0.44
## The same for Compatibility with shadows, which encodes the two lights each and adds them: a faint light there still
## shows strongly, so the sun keeps less.
const SUN_KEPT_ADDED := 0.14
const AIR_KEPT_ADDED := 0.62
## The board's light would leave what stands on it nearly black, so the model and the pieces make up for it (lift()):
## this much of the day's linear light, red, green and blue, is what the sketch's dusk light left on its toy.
const TOY_KEPT := Color(0.214, 0.271, 0.649)
## How high the sun stands over an upward face, to add its light to the sky's.
const SUN_ON_UP := 0.869
## The moon's shadow is soft, as in the sketch: the day's would cut a near black shape into the navy board.
const SHADOW_OPACITY_DUSK := 0.45
## Light energy is mixed as the screen shows it, so that the picture darkens evenly.
const SCREEN_GAMMA := 2.2
## A renderer that matches Compatibility goes over from its own day's light to Compatibility's in this part of the fall
## (1 is all of it), both its split of sun and sky and what its sum lacks or adds, so that nothing steps at the day.
const SPLIT_BY := 0.2
## The linear paint the one sum is worked out for. Near black the screen's curve is flat, so no single one is right for
## all: the board's cream wants a light one, the dim channel of a bright piece a dark one.
const PAINT_FOR_ALL := 0.6

var _sun: DirectionalLight3D
var _env: Environment
var _sun_kept: float
var _air_kept: float
## Whether this renderer shows in one linear sum what Compatibility shows with its two passes (see matches_added).
var _matches: bool
## The day's energies the two passes are worked out from; this renderer's own, unless it matches Compatibility.
var _sun_base: float
var _air_base: float
## The sun's and the sky light's energy of the present dusk, before any matching: what lift() counts with.
var _sun_now: float
var _air_now: float
## The day's values, as found.
var _sky_day: Color
var _sun_day: Color
var _sun_energy_day: float
var _air_day: Color
var _air_energy_day: float
var _shadow_day: float
## For a shader that works the two passes out itself (the toy's), when matching and at dusk: linear color times energy
## of Compatibility's sun and sky light, then of the sun and sky light set here. All black otherwise.
var passes := no_passes()
var _dark := 0.0
var _back_from_s := -1.0
var _back_dark := 0.0
var _changed := false


## adds: whether the renderer adds the sun's light as a second pass (see adds_light). matches: whether it is to show
## what Compatibility shows with that pass, though it sums the lights itself (see matches_added).
func _init(sun: DirectionalLight3D, env: Environment, adds: bool, matches: bool = false) -> void:
	_sun = sun
	_env = env
	_matches = matches
	_sun_kept = SUN_KEPT_ADDED if adds or matches else SUN_KEPT
	_air_kept = AIR_KEPT_ADDED if adds or matches else AIR_KEPT
	_sun_base = sun.light_energy * (Light.SUN_ENERGY_TWO_PASSES / Light.SUN_ENERGY if matches else 1.0)
	_air_base = env.ambient_light_energy * (Light.AIR_ENERGY_TWO_PASSES / Light.AIR_ENERGY if matches else 1.0)
	_sky_day = env.background_color
	_sun_day = sun.light_color
	_sun_energy_day = sun.light_energy
	_air_day = env.ambient_light_color
	_air_energy_day = env.ambient_light_energy
	_shadow_day = sun.shadow_opacity


static func adds_light(sun: DirectionalLight3D) -> bool:
	return sun.shadow_enabled and RenderingServer.get_current_rendering_method() == "gl_compatibility"


## The mobile renderer (the iPhone's) sums the lights in linear light; with shadows it is lit so that it shows what
## Compatibility (the TV's and the tablet's) does. Without shadows Compatibility sums them too.
static func matches_added(sun: DirectionalLight3D) -> bool:
	return sun.shadow_enabled and RenderingServer.get_current_rendering_method() != "gl_compatibility"


## How far the evening has fallen t_s seconds after the ending began: 0 day, 1 dusk.
static func dark_at(t_s: float) -> float:
	var dark := _even(_part(t_s, DUSK_AT_S, DUSK_S)) - _even(_part(t_s, DAWN_AT_S, DAWN_S))
	return dark if dark > DAY_DARK else 0.0


## Lights the picture as at t_s and returns how dark it is.
func apply(t_s: float) -> float:
	_dark = dark_at(t_s)
	if _back_from_s >= 0.0:
		_dark = _back_dark * (1.0 - _even(_part(t_s, _back_from_s, BACK_S)))
	if _dark <= DAY_DARK:
		restore()
	else:
		_write(_dark)
	return _dark


## The linear factor, red, green and blue, for the paint of what stands on the board, so that under the light apply()
## set it is as bright as in the sketch. White by day.
func lift() -> Color:
	if _dark <= DAY_DARK:
		return Color.WHITE
	var day := _on_up(_sun_day, _sun_base, _air_day, _air_base)
	var now := _on_up(_between(_sun_day, SUN_DUSK, _dark), _sun_now, _between(_air_day, AIR_DUSK, _dark), _air_now)
	return Color(_energy(day.r, TOY_KEPT.r, _dark) / now.r, _energy(day.g, TOY_KEPT.g, _dark) / now.g,
		_energy(day.b, TOY_KEPT.b, _dark) / now.b)


## The sun's and the sky's light together on an upward face, linear.
static func _on_up(sun: Color, sun_energy: float, air: Color, air_energy: float) -> Color:
	return sun.srgb_to_linear() * (sun_energy * SUN_ON_UP) + air.srgb_to_linear() * air_energy


## From t_s on, apply() leads from the present dusk back to day in BACK_S.
func go_back(t_s: float) -> void:
	_back_from_s = t_s
	_back_dark = _dark


## The day's values at once.
func restore() -> void:
	if not _changed or not is_instance_valid(_sun):
		return
	_env.background_color = _sky_day
	_env.ambient_light_color = _air_day
	_env.ambient_light_energy = _air_energy_day
	_sun.light_color = _sun_day
	_sun.light_energy = _sun_energy_day
	_sun.shadow_opacity = _shadow_day
	passes = no_passes()
	_changed = false


static func no_passes() -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(4)
	return out


func _write(dark: float) -> void:
	_changed = true
	_env.background_color = _between(_sky_day, SKY_DUSK, dark)
	_air_now = _energy(_air_base, _air_kept, dark)
	_sun_now = _energy(_sun_base, _sun_kept, dark)
	var air := _between(_air_day, AIR_DUSK, dark)
	var sun := _between(_sun_day, SUN_DUSK, dark)
	if _matches:
		_write_one_sum(sun, air, dark)
	else:
		_env.ambient_light_color = air
		_env.ambient_light_energy = _air_now
		_sun.light_color = sun
		_sun.light_energy = _sun_now
	_sun.shadow_opacity = lerpf(_shadow_day, SHADOW_OPACITY_DUSK, dark)


## The lights that show on an upward face, in one linear sum, what the two passes of sun and air show there: the screen
## adds the two as it shows them. The shadows take only the sun away, in both, so the sky light stays Compatibility's
## own and the sun is what is left.
func _write_one_sum(sun: Color, air: Color, dark: float) -> void:
	var from_sun := sun.srgb_to_linear() * (_sun_now * SUN_ON_UP)
	var from_air := air.srgb_to_linear() * _air_now
	var both := _two_passes_sum(from_sun, from_air)
	var day_air := _air_day.srgb_to_linear() * _air_energy_day
	var over := clampf(dark / SPLIT_BY, 0.0, 1.0)
	var sky := day_air.lerp(from_air, over)
	# By day Compatibility's two passes don't give quite this renderer's own light: that gap fades out with the split.
	var day_there := _two_passes_sum(_sun_day.srgb_to_linear() * (_sun_base * SUN_ON_UP),
		_air_day.srgb_to_linear() * _air_base)
	var gap := _on_up(_sun_day, _sun_energy_day, _air_day, _air_energy_day) - day_there
	var rest := both + gap * (1.0 - over) - sky
	_write_light(sky, rest)
	passes = PackedVector3Array([_rgb(from_sun / SUN_ON_UP), _rgb(from_air), _rgb(rest / SUN_ON_UP), _rgb(sky)])


## What the screen's sum of the two passes is as one linear light; one gray (PAINT_FOR_ALL) stands for all paints.
static func _two_passes_sum(from_sun: Color, from_air: Color) -> Color:
	var shown := (from_sun * PAINT_FOR_ALL).linear_to_srgb() + (from_air * PAINT_FOR_ALL).linear_to_srgb()
	return shown.srgb_to_linear() * (1.0 / PAINT_FOR_ALL)


static func _rgb(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b)


## Sets the two lights to these linear colors times energies.
func _write_light(sky: Color, sun: Color) -> void:
	var air_most := maxf(sky.r, maxf(sky.g, sky.b))
	var sun_most := maxf(sun.r, maxf(sun.g, sun.b))
	_env.ambient_light_color = _hue(sky, air_most)
	_env.ambient_light_energy = maxf(air_most, 0.0)
	_sun.light_color = _hue(sun, sun_most)
	_sun.light_energy = maxf(sun_most, 0.0) / SUN_ON_UP


## The light's color with its largest channel, most, taken out; black for a light with nothing in it.
static func _hue(light: Color, most: float) -> Color:
	if most <= 0.0:
		return Color.BLACK
	return Color(maxf(light.r, 0.0) / most, maxf(light.g, 0.0) / most, maxf(light.b, 0.0) / most).linear_to_srgb()


static func _between(day: Color, dusk: Color, dark: float) -> Color:
	return day.lerp(dusk, dark) + SUNSET * (4.0 * dark * (1.0 - dark))


static func _energy(day: float, kept: float, dark: float) -> float:
	var seen := lerpf(pow(day, 1.0 / SCREEN_GAMMA), pow(day * kept, 1.0 / SCREEN_GAMMA), dark)
	return pow(seen, SCREEN_GAMMA)


static func _part(t_s: float, from_s: float, long_s: float) -> float:
	return clampf((t_s - from_s) / long_s, 0.0, 1.0)


static func _even(u: float) -> float:
	return u + LEAN * u * (1.0 - u)
