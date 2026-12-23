## The evening of the ending: dusk falls while the model grows, holds while the fireworks burst, then day comes back.
## It changes only the sun, the sky light and the background it is given, from whatever they are now, and puts exactly
## those values back: at the end, after a skip and with restore(). Everything follows from the time the caller gives.
extends RefCounted

## Full dusk before the first burst opens (2.1 s); day again as the ending ends (6 s). The golden burst's hanging
## trails still fall while the day comes back, as in the sketch the owner picked.
const DUSK_AT_S := 0.45
const DUSK_S := 1.6
const DAWN_AT_S := 4.4
const DAWN_S := 1.6
## The way back after a skip, as long as the dawn: 1 s would change the picture by 7 percent within 0.1 s, 1.5 s by
## just over 5.
const BACK_S := 1.6
## How much of a smoothstep a fall or rise has; more makes its middle faster than 5 percent within 0.1 s.
const SOFT_PART := 0.15
## Below this the day's own values are written, not ones computed back from them.
const DAY_DARK := 1.0e-6
## The dusk's colors: deep blue around the board, and blue light so that the cream board turns to night blue.
const SKY_DUSK := Color("#222c60")
const SUN_DUSK := Color("#b4bcff")
const AIR_DUSK := Color("#4c66e6")
## Halfway the light is a little violet, as at sunset, and not gray.
const SUNSET := Color(0.035, -0.0204, 0.1, 0.0)
## How much of the day's sun and sky light stays at full dusk.
const SUN_KEPT := 0.11
const AIR_KEPT := 0.44
## The same for Compatibility with shadows, which encodes the two lights each and adds them: a faint light there still
## shows strongly, so the sun keeps less.
const SUN_KEPT_ADDED := 0.25
const AIR_KEPT_ADDED := 0.62
## Light energy is mixed as the screen shows it, so that the picture darkens evenly.
const SCREEN_GAMMA := 2.2

var _sun: DirectionalLight3D
var _env: Environment
var _sun_kept: float
var _air_kept: float
## The day's values, as found.
var _sky_day: Color
var _sun_day: Color
var _sun_energy_day: float
var _air_day: Color
var _air_energy_day: float
var _dark := 0.0
var _back_from_s := -1.0
var _back_dark := 0.0
var _changed := false


## adds: whether the renderer adds the sun's light as a second pass (see adds_light).
func _init(sun: DirectionalLight3D, env: Environment, adds: bool) -> void:
	_sun = sun
	_env = env
	_sun_kept = SUN_KEPT_ADDED if adds else SUN_KEPT
	_air_kept = AIR_KEPT_ADDED if adds else AIR_KEPT
	_sky_day = env.background_color
	_sun_day = sun.light_color
	_sun_energy_day = sun.light_energy
	_air_day = env.ambient_light_color
	_air_energy_day = env.ambient_light_energy


static func adds_light(sun: DirectionalLight3D) -> bool:
	return sun.shadow_enabled and RenderingServer.get_current_rendering_method() == "gl_compatibility"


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
	_changed = false


func _write(dark: float) -> void:
	_changed = true
	_env.background_color = _between(_sky_day, SKY_DUSK, dark)
	_env.ambient_light_color = _between(_air_day, AIR_DUSK, dark)
	_env.ambient_light_energy = _energy(_air_energy_day, _air_kept, dark)
	_sun.light_color = _between(_sun_day, SUN_DUSK, dark)
	_sun.light_energy = _energy(_sun_energy_day, _sun_kept, dark)


static func _between(day: Color, dusk: Color, dark: float) -> Color:
	return day.lerp(dusk, dark) + SUNSET * (4.0 * dark * (1.0 - dark))


static func _energy(day: float, kept: float, dark: float) -> float:
	var seen := lerpf(pow(day, 1.0 / SCREEN_GAMMA), pow(day * kept, 1.0 / SCREEN_GAMMA), dark)
	return pow(seen, SCREEN_GAMMA)


static func _part(t_s: float, from_s: float, long_s: float) -> float:
	return clampf((t_s - from_s) / long_s, 0.0, 1.0)


static func _even(u: float) -> float:
	return lerpf(u, u * u * (3.0 - 2.0 * u), SOFT_PART)
