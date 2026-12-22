## The speed log of one race: the speed test's lines, with the scene named "race".
extends RefCounted

const SpeedLog := preload("res://scripts/speed_log.gd")
const Graphics := preload("res://scripts/graphics.gd")

const NO_EXTRA: Dictionary = {}

## The run's last line, once finish() was called.
var final_line := ""
## True once close() ran.
var closed := false

var _viewport: Viewport
var _graphics: Graphics
var _log: SpeedLog
var _last_usec := 0
var _clock: Callable
# Kept and refilled each picture.
var _sample := {}


## clock gives microseconds, as Time.get_ticks_usec does.
func _init(viewport: Viewport, graphics: Graphics, clock: Callable = Time.get_ticks_usec) -> void:
	_viewport = viewport
	_graphics = graphics
	_clock = clock
	_log = SpeedLog.new("race", {
		"size": Vector2i(viewport.get_visible_rect().size), "scale": graphics.drawing_scale(), "msaa": graphics.msaa(),
		"renderer": "%s/%s" % [RenderingServer.get_current_rendering_method(),
			RenderingServer.get_current_rendering_driver_name()],
	})
	RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), true)


## Once a picture. rules_ms: what the rules and the drivers took, below 0 when no step ran.
func frame(rules_ms: float) -> void:
	# The frame time is read from the clock: the engine's delta is smoothed.
	var now: int = _clock.call()
	if _last_usec > 0:
		var frame_ms := (now - _last_usec) / 1000.0
		SpeedLog.sample_into(_viewport, _sample)
		if rules_ms >= 0.0:
			_sample["rules_ms"] = rules_ms
		else:
			_sample.erase("rules_ms")
		# The extra fields are only read when a line is printed.
		_log.add(frame_ms, _sample, _extra() if _log.line_due(frame_ms) else NO_EXTRA)
	_last_usec = now


func finish() -> void:
	final_line = _log.finish(_extra())


func close() -> void:
	closed = true
	RenderingServer.viewport_set_measure_render_time(_viewport.get_viewport_rid(), false)


func _extra() -> Dictionary:
	var drawn := _graphics.drawn_size(_viewport.get_visible_rect().size)
	# The race casts no sun shadows, whatever the saved choice says (race_world.gd).
	var extra := {"shadows": 0, "fps_cap": _graphics.fps_cap(), "screen_hz": "%.2f" % _graphics.reported_hz(),
		"upscale": _graphics.upscale_field(), "drawn": "%dx%d" % [drawn.x, drawn.y]}
	extra.merge(_graphics.metalfx_fields())
	return extra
