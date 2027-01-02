## Frame speed numbers. Call add() once a frame with the frame time; it prints one SPEED line every 10 s, and
## finish() prints the SPEED-FINAL line for the whole run. The first 5 s are left out.
extends RefCounted

const Style := preload("res://scripts/style.gd")
const RulesLoad := preload("res://scripts/rules_load.gd")
const SKIP_MS := 5000.0
const WINDOW_MS := 10000.0
## The least height a finger can hit.
static var MIN_TOUCH_PX: float = preload("res://scripts/limits.gd").MIN_TOUCH_PX
## A row's box is at most this many times its text size (Nunito's line height, rounded up to whole px), so rows this far
## apart don't run into each other.
const LINE_PER_SIZE := 1.45
## The corner buttons start at 0.77 of the width (corner_button). The rows keep to the left of them, from 0.06 with a
## gap of 0.02, so a long row shrinks, and then wraps, rather than running under Back or Older.
const ROWS_SHARE_OF_WIDTH := 0.69
## The smallest readable text (tests/readability.gd): this many logical px on a screen lower than a tablet's
## height, else a share of the height.
const PHONE_UNDER_HEIGHT_PX := 600.0
const PHONE_MIN_TEXT_PX := 14
const MIN_TEXT_SHARE := 0.025

var scene: String
## size (Vector2i, the drawing size), scale, msaa, renderer.
var info: Dictionary

var _elapsed_ms := 0.0
var _window_ms := 0.0
var _window := _new_part()
var _run := _new_part()
var _last := {}
var _final := {}


func _init(scene_name: String, run_info: Dictionary) -> void:
	scene = scene_name
	info = run_info


## The engine's numbers for one frame. Turn measuring on first:
## RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), true)
static func sample(viewport: Viewport) -> Dictionary:
	var out := {}
	sample_into(viewport, out)
	return out


## sample() into a dictionary the caller keeps, so that none is made each picture.
static func sample_into(viewport: Viewport, out: Dictionary) -> void:
	var rid := viewport.get_viewport_rid()
	out["gpu_ms"] = RenderingServer.viewport_get_measured_render_time_gpu(rid)
	out["cpu_ms"] = RenderingServer.viewport_get_measured_render_time_cpu(rid)
	out["draws"] = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	out["prims"] = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	out["static_mb"] = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0


## frames, avg_ms, p95_ms (nearest rank), max_ms, over20 and over33 (strictly over 20 and 33.3 ms).
static func stats(ms: Array[float]) -> Dictionary:
	var sorted := ms.duplicate()
	sorted.sort()
	var n := sorted.size()
	var total := 0.0
	var over20 := 0
	var over33 := 0
	for v: float in sorted:
		total += v
		over20 += int(v > 20.0)
		over33 += int(v > 33.3)
	return {
		"frames": n,
		"avg_ms": total / n if n else 0.0,
		"p95_ms": sorted[ceili(n * 95 / 100.0) - 1] if n else 0.0,
		"max_ms": sorted[n - 1] if n else 0.0,
		"over20": over20,
		"over33": over33,
	}


## Prints one line of another speed log (race_timers.gd), so that the printing stays here.
static func put(line: String) -> String:
	print(line)
	return line


## True when add() with this frame time will print a line, so that a caller can make the line's extra fields only then.
func line_due(dt_ms: float) -> bool:
	return _elapsed_ms >= SKIP_MS and _window_ms + dt_ms >= WINDOW_MS


## Returns the SPEED line when this frame completes a 10 s window, else "".
func add(dt_ms: float, engine: Dictionary = {}, extra: Dictionary = {}) -> String:
	var started_at := _elapsed_ms
	_elapsed_ms += dt_ms
	if started_at < SKIP_MS:
		return ""
	_last = engine
	for part: Dictionary in [_window, _run]:
		var frames: Array[float] = part.ms
		frames.append(dt_ms)
		part.gpu += engine.get("gpu_ms", 0.0)
		part.cpu += engine.get("cpu_ms", 0.0)
		if engine.has("rules_ms"):
			var rules: Array[float] = part.rules
			rules.append(engine.rules_ms)
	_window_ms += dt_ms
	if _window_ms < WINDOW_MS:
		return ""
	var line := _line("SPEED", _numbers(_window), extra)
	print(line)
	_window = _new_part()
	_window_ms = 0.0
	return line


func finish(extra: Dictionary = {}) -> String:
	_final = _numbers(_run)
	var line := _line("SPEED-FINAL", _final, extra)
	print(line)
	return line


## Short rows with the final numbers, for the screen. Valid after finish().
func screen_rows() -> Array[String]:
	var n := _final
	var rows: Array[String] = [
		"%s: %d frames, %.0f s, %.1f a second" % [scene, n.frames, n.seconds, n.per_s],
		"avg %.2f ms   p95 %.2f ms" % [n.avg_ms, n.p95_ms],
		"slowest %.2f ms" % n.max_ms,
		"over 20 ms: %d   over 33 ms: %d" % [n.over20, n.over33],
		"gpu %.2f ms   cpu %.2f ms" % [n.gpu_ms, n.cpu_ms],
		# One row for the three, so that the panel keeps room for speed.gd's rows without smaller text.
		"draws %d   triangles %d   memory %.1f MB" % [n.draws, n.prims, n.static_mb],
		"%dx%d  scale %.2f  msaa %d" % [info.size.x, info.size.y, info.scale, info.msaa],
		str(info.renderer),
	]
	if n.has("rules"):
		rows.append("rules %.2f  p95 %.2f  max %.2f ms" % [n.rules.avg_ms, n.rules.p95_ms, n.rules.max_ms])
	return rows


## A full-screen panel with the rows, large enough to read from a photo. The rows keep to safe (empty: the screen).
static func panel(rows: Array[String], screen: Vector2, safe := Rect2()) -> Control:
	var area := safe if safe.has_area() else Rect2(Vector2.ZERO, screen)
	var back := ColorRect.new()
	back.name = "SpeedPanel"
	back.color = Style.PAPER
	back.size = screen
	var room_px := area.size.x * ROWS_SHARE_OF_WIDTH
	var floor_px := PHONE_MIN_TEXT_PX if screen.y < PHONE_UNDER_HEIGHT_PX else ceili(screen.y * MIN_TEXT_SHARE)
	# A row too wide even at the smallest text takes a second line.
	var lines: Array[int] = []
	var total := 0
	for row: String in rows:
		lines.append(2 if _width(row, floor_px) > room_px else 1)
		total += lines[-1]
	# Room for 10 lines at the usual spacing; more lines move closer together.
	var spacing := minf(0.092, 0.92 / maxi(total, 1))
	var text_size := _fit_width(rows, int(area.size.y * minf(0.06, spacing / LINE_PER_SIZE)), room_px, floor_px)
	var above := 0
	for i in rows.size():
		var row := Style.label(rows[i], Style.number_font(), text_size)
		row.name = "Row%d" % i
		# Set before the box is placed: a box once sized as one line stays that wide until the next layout.
		if lines[i] > 1:
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_theme_constant_override("line_spacing", 0)
		row.position = area.position + Vector2(area.size.x * 0.06, area.size.y * (0.05 + spacing * above))
		if lines[i] > 1:
			row.size = Vector2(room_px, area.size.y * spacing * lines[i])
		above += lines[i]
		back.add_child(row)
	return back


## The largest text size up to size, and not under floor_px, at which each row keeps to its lines: one, or two for
## a row too wide at floor_px.
static func _fit_width(rows: Array[String], size: int, room_px: float, floor_px: int) -> int:
	var font := Style.number_font()
	var fitted := maxi(size, floor_px)
	for row: String in rows:
		var wraps := _width(row, floor_px) > room_px
		while fitted > floor_px and (_wrapped_lines(font, row, room_px, fitted) > 2 if wraps
				else _width(row, fitted) > room_px):
			fitted -= 1
	return fitted


static func _width(row: String, size: int) -> float:
	return Style.number_font().get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func _wrapped_lines(font: Font, row: String, room_px: float, size: int) -> int:
	var height := font.get_multiline_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, room_px, size).y
	return roundi(height / font.get_height(size))


## A touch button at the panel's top right; slot 0 is the top one, slot 1 under it.
static func corner_button(text: String, area: Rect2, slot: int) -> Button:
	var b := Style.button(text)
	b.add_theme_font_size_override("font_size", int(area.size.y * 0.07))
	b.size = Vector2(area.size.x * 0.2, maxf(area.size.y * 0.16, MIN_TOUCH_PX))
	b.position = Vector2(area.end.x - b.size.x - area.size.x * 0.03,
		area.position.y + area.size.y * 0.03 + slot * (b.size.y + area.size.y * 0.03))
	return b


func _numbers(part: Dictionary) -> Dictionary:
	var ms: Array[float] = part.ms
	var out := stats(ms)
	var total := 0.0
	for v in ms:
		total += v
	out.seconds = total / 1000.0
	# Pictures a second over the whole part; 0 when nothing was recorded.
	out.per_s = ms.size() / out.seconds if out.seconds > 0.0 else 0.0
	out.gpu_ms = part.gpu / maxi(ms.size(), 1)
	out.cpu_ms = part.cpu / maxi(ms.size(), 1)
	out.draws = _last.get("draws", 0)
	out.prims = _last.get("prims", 0)
	out.static_mb = _last.get("static_mb", 0.0)
	var rules: Array[float] = part.rules
	if not rules.is_empty():
		out.rules = stats(rules)
	return out


static func _new_part() -> Dictionary:
	return {"ms": [] as Array[float], "rules": [] as Array[float], "gpu": 0.0, "cpu": 0.0}


func _line(prefix: String, n: Dictionary, extra: Dictionary) -> String:
	var line := ("%s scene=%s seconds=%.1f frames=%d avg_ms=%.2f p95_ms=%.2f max_ms=%.2f over20=%d over33=%d"
		+ " per_s=%.1f gpu_ms=%.2f cpu_ms=%.2f draws=%d prims=%d static_mb=%.1f size=%dx%d scale=%.2f msaa=%d renderer=%s") % [
		prefix, scene, n.seconds, n.frames, n.avg_ms, n.p95_ms, n.max_ms, n.over20, n.over33, n.per_s, n.gpu_ms,
		n.cpu_ms, n.draws, n.prims, n.static_mb, info.size.x, info.size.y, info.scale, info.msaa, info.renderer]
	if n.has("rules"):
		line += RulesLoad.fields(n.rules)
	for key: String in extra:
		line +=" %s=%s" % [key, extra[key]]
	return line
