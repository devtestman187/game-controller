## --scene=title: a self-running speed trial of the title screen, never part of the game. It builds the title's world
## one step a picture and tells the longest step, lays the title page over it, then measures 10 s of the show and 10 s
## of the calm that follows, one TITLE line each. --rest measures 10 s of the standing title instead, with no show.
## --shot=<folder> saves pictures at set times after the show begins (on a PC).
extends Node3D

signal finished
signal back_requested

const TitleWorld := preload("res://scripts/title/title_world.gd")
const TitleName := preload("res://scripts/title/title_name.gd")
const TitlePage := preload("res://scripts/party/screens/title_page.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Flags := preload("res://scripts/flags.gd")
const Graphics := preload("res://scripts/graphics.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")

## The TV's picture, which a PC's window is scaled to.
const SIZE := Vector2i(1920, 1080)
const PART_MS := 10000.0
## When --shot takes its pictures, in seconds after the show begins.
const SHOTS_S: Array[float] = [1.0, 3.5, 6.0, 7.5, 20.0]
## A picture that takes longer than this is late (50 pictures a second).
const LATE_MS := 20.0

var flags: Flags
var safe: Variant = null
var graphics: Graphics
## Set before adding to the tree to measure another world (tests).
var world: TitleWorld = TitleWorld.new()
## The lines printed so far.
var lines: Array[String] = []
var save_shot: Callable = _save_shot

var _todo: Array[Step] = []
var _built := false
var _steps := 0
var _longest_step_ms := 0.0
var _parts: Array[String] = []
var _ms: Array[float] = []
var _part_ms := 0.0
var _since_begin_ms := 0.0
var _shot := 0
var _most := {"draws": 0, "triangles": 0}
var _last_usec := 0
var _scaled := []


func _enter_tree() -> void:
	if flags == null:
		flags = Flags.parse([])
	if graphics == null:
		graphics = Graphics.new()
	graphics.use_flags(flags)
	graphics.apply(get_viewport())


func _ready() -> void:
	var window := get_window()
	_scaled = [window.content_scale_mode, window.content_scale_size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_size = SIZE
	_parts.assign(["rest"] if flags.rest else ["show", "calm"])
	_lay_title()
	add_child(world)
	_todo = world.steps()
	_steps = _todo.size()


func _exit_tree() -> void:
	graphics.restore()
	var window := get_window()
	window.content_scale_mode = _scaled[0]
	window.content_scale_size = _scaled[1]


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last_usec) / 1000.0 if _last_usec > 0 else 0.0
	_last_usec = now
	advance(ms)


## One picture that took `ms`: runs the next step while the world is being built, and counts the picture after that.
func advance(ms: float) -> void:
	if not _built:
		_build_one()
	elif not _parts.is_empty():
		_count(ms)


# The page over the world, as the title will have it, and the name handed to the world to move.
func _lay_title() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var area := SafeArea.of(get_viewport(), safe)
	var page := TitlePage.new()
	var others: Array[StringName] = [&"play"]
	page.build(&"host", others)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(page)
	page.refresh(area)
	# The wooden name and the toys take the place of the page's plain name and flat faces.
	for child in page.get_children():
		if child.name == &"Name" or str(child.name).begins_with("Face"):
			(child as Control).visible = false
	var name_sign := TitleName.new()
	layer.add_child(name_sign)
	var name_rect := TitlePage.name_rect(area)
	name_sign.lay_out(name_rect)
	world.name_sign = name_sign
	world.lay_out(area, name_rect.end.y, TitlePage.buttons_top(area))


# The show begins on the picture after the last step: that picture's time is the step's and is counted nowhere.
func _build_one() -> void:
	if not _todo.is_empty():
		var step: Step = _todo.pop_front()
		var from := Time.get_ticks_usec()
		step.run.call()
		_longest_step_ms = maxf(_longest_step_ms, (Time.get_ticks_usec() - from) / 1000.0)
		return
	_built = true
	_say("TITLE steps=%d longest_ms=%.2f" % [_steps, _longest_step_ms])
	world.begin(not flags.rest)
	world.resting = flags.rest


func _count(ms: float) -> void:
	_ms.append(ms)
	_part_ms += ms
	_since_begin_ms += ms
	var sample := SpeedLog.sample(get_viewport())
	_most.draws = maxi(_most.draws, sample.draws)
	_most.triangles = maxi(_most.triangles, sample.prims)
	while _shot < SHOTS_S.size() and _since_begin_ms >= SHOTS_S[_shot] * 1000.0 - 0.01:
		if flags.shots != "":
			save_shot.call("%s/title_%.1f.png" % [flags.shots, SHOTS_S[_shot]])
		_shot += 1
	if _part_ms >= PART_MS - 0.01:
		_end_part()


func _end_part() -> void:
	var stats := SpeedLog.stats(_ms)
	var sorted := _ms.duplicate()
	sorted.sort()
	var middle: float = sorted[ceili(sorted.size() / 2.0) - 1]
	var late := 0
	for one in _ms:
		late += int(one > LATE_MS)
	_say("TITLE part=%s p50=%.2f p95=%.2f longest=%.2f late100=%.1f draws=%d triangles=%d" % [_parts.pop_front(),
		middle, stats.p95_ms, stats.max_ms, 100.0 * late / _ms.size(), _most.draws, _most.triangles])
	_ms.clear()
	_part_ms = 0.0
	_most = {"draws": 0, "triangles": 0}
	if _parts.is_empty():
		finished.emit()


func _say(line: String) -> void:
	lines.append(SpeedLog.put(line))


func _save_shot(path: String) -> void:
	var error := get_viewport().get_texture().get_image().save_png(path)
	if error != OK:
		push_error("no picture at %s: %d" % [path, error])
