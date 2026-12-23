## The --timers switch: while the host's race screen is open, one TIMERS line every 5 s, to be read from a device's log.
## It holds numbers only. Without the switch none of these is made.
extends RefCounted

const SpeedLog := preload("res://scripts/speed_log.gd")

## The parts of a picture that are timed, and their names in the line, in this order.
enum Part { RULES, WHALE, CARS, RANKING, EFFECTS }
const NAMES: Array[String] = ["rules_ms", "whale_ms", "cars_ms", "ranking_ms", "effects_ms"]
## A line covers this long: long enough to even out single slow pictures, short enough to follow a race.
const WINDOW_US := 5_000_000
## A picture longer than this is late: the gate's limit on a 60 Hz screen.
const LATE_US := 20_000

var _viewport: Viewport
var _clock: Callable
## When this picture began, below 0 before the first, and when the last part ended.
var _began_us := -1
var _marked_us := 0
# The window's sums.
var _pictures := 0
var _late := 0
var _total_us := 0
var _part_us: Array[int] = []
var _cpu_ms := 0.0
var _gpu_ms := 0.0
# The engine's numbers, kept and refilled each picture.
var _sample := {}


## clock gives microseconds, as Time.get_ticks_usec does.
func _init(viewport: Viewport, clock: Callable = Time.get_ticks_usec) -> void:
	_viewport = viewport
	_clock = clock
	_part_us.resize(NAMES.size())
	_part_us.fill(0)
	RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), true)


## At the start of each picture. Returns the line when the pictures before this one complete 5 s, else "".
func start() -> String:
	var now: int = _clock.call()
	var line := ""
	if _began_us >= 0:
		line = _count(now - _began_us)
	_began_us = now
	_marked_us = now
	return line


## The time since the last call of this or of start() was that part's.
func done(part: Part) -> void:
	var now: int = _clock.call()
	_part_us[part] += now - _marked_us
	_marked_us = now


func close() -> void:
	RenderingServer.viewport_set_measure_render_time(_viewport.get_viewport_rid(), false)


func _count(picture_us: int) -> String:
	_pictures += 1
	_late += int(picture_us > LATE_US)
	_total_us += picture_us
	SpeedLog.sample_into(_viewport, _sample)
	var cpu_ms: float = _sample.cpu_ms
	var gpu_ms: float = _sample.gpu_ms
	_cpu_ms += cpu_ms
	_gpu_ms += gpu_ms
	if _total_us < WINDOW_US:
		return ""
	var line := SpeedLog.put(_line())
	_pictures = 0
	_late = 0
	_total_us = 0
	_part_us.fill(0)
	_cpu_ms = 0.0
	_gpu_ms = 0.0
	return line


func _line() -> String:
	var line := "TIMERS pictures=%d per_s=%.1f late=%d" % [_pictures, _pictures * 1e6 / _total_us, _late]
	for part in NAMES.size():
		line += " %s=%.2f" % [NAMES[part], _part_us[part] / 1000.0 / _pictures]
	return line + " render_cpu_ms=%s render_gpu_ms=%s draws=%d triangles=%d" % [
		_engine_ms(_cpu_ms), _engine_ms(_gpu_ms), _sample.draws, _sample.prims]


# Some renderers measure no time and give 0 throughout: shown as "-", so that it is not read as a real 0.
func _engine_ms(sum_ms: float) -> String:
	return "%.2f" % (sum_ms / _pictures) if sum_ms > 0.0 else "-"
