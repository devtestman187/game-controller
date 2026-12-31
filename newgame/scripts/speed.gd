## The speed test scene: the Wind-Up Rally loop around a toy town with 8 cars, seen by one fixed camera. Everything
## that moves is placed from the scene time alone (set_time), so the same time gives the same picture.
## Standing things are one merged mesh plus MultiMeshes and have their shade baked on the ground; only what moves
## casts a real shadow.
## Each picture also does the stand-in work of the real game (stand_in.gd). Frame numbers go to speed_log.gd, and the
## final ones stay on screen after --seconds.
## This script runs the time, the flags and the log and connects the parts (speed_view, speed_cars, speed_town,
## speed_props).
extends Node3D

signal finished
## The Back button was pressed.
signal back_requested

const Flags := preload("res://scripts/flags.gd")
const Track := preload("res://scripts/track.gd")
const Models := preload("res://scripts/models.gd")
const StandIn := preload("res://scripts/stand_in.gd")
const RulesLoad := preload("res://scripts/rules_load.gd")
const Hud := preload("res://scripts/hud.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const View := preload("res://scripts/speed_view.gd")
const Cars := preload("res://scripts/speed_cars.gd")
const Town := preload("res://scripts/speed_town.gd")
const Props := preload("res://scripts/speed_props.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Graphics := preload("res://scripts/graphics.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const SpeedResult := preload("res://scripts/speed_result.gd")

## Set before the scene enters the tree.
var flags: Flags
## The graphics choices; set before the scene enters the tree, else the saved ones are read.
var graphics: Graphics
## Replaces the safe area (safe_area.gd) in tests.
var safe: Variant = null
## Where the finished run is kept; set by the start page, null keeps nothing.
var results: SpeedResults = null
## The local day and time; tests replace it.
var clock := func() -> String: return Time.get_datetime_string_from_system(false, true).left(16)
var time := 0.0
var cars: Array[Node3D] = []
var wheels: MultiMeshInstance3D
var keys: MultiMeshInstance3D
var rabbit: MeshInstance3D
var sun: DirectionalLight3D
var camera: Camera3D
var hud: Hud
var stand_in := StandIn.new()
## The real rules work, null without --rules.
var rules: RulesLoad = null
## The SPEED-FINAL line, empty until --seconds is over.
var final_line := ""

var _kit := Kit.new()
var _view := View.new()
var _fleet := Cars.new(_kit)
var _log: SpeedLog
var _last_usec := 0
var _time_is_up := false
var _way_back: Button


func _ready() -> void:
	if flags == null:
		flags = Flags.parse([])
	_build_world()
	hud = Hud.new(PlayerColors.all())
	add_child(hud)
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()
	set_time(0.0)
	_way_back = _add_back(SafeArea.of(get_viewport(), safe))
	if flags.rules == "rally":
		rules = RulesLoad.new()
	if not stand_in.open():
		push_error("no loopback sockets: the speed numbers lack the messages")
	_start_log()


func _enter_tree() -> void:
	if graphics == null:
		graphics = Graphics.new()
	graphics.use_flags(flags if flags != null else Flags.parse([]))
	graphics.apply(get_viewport())


func _exit_tree() -> void:
	var view := get_viewport()
	graphics.restore()
	RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), false)
	stand_in.close()
	if view.size_changed.is_connected(_fit_camera):
		view.size_changed.disconnect(_fit_camera)


func _process(delta: float) -> void:
	var rules_ms := 0.0
	if rules == null:
		StandIn.busy(flags.work_ms)
	else:
		rules_ms = rules.picture(delta, graphics.fps_cap())
	stand_in.exchange()
	# The frame time is read from the clock: the engine's delta is smoothed.
	var now := Time.get_ticks_usec()
	if _last_usec > 0 and not _time_is_up:
		var sample := SpeedLog.sample(get_viewport())
		# No number when no step ran, so the rules numbers count steps only.
		if rules != null and rules_ms >= 0.0:
			sample.rules_ms = rules_ms
		_log.add((now - _last_usec) / 1000.0, sample, _extra())
	_last_usec = now
	advance(delta)


## Moves the scene on. Once, when --seconds is over, puts the final numbers up and sends finished. The picture keeps
## running.
func advance(delta: float) -> void:
	set_time(time + delta)
	if not _time_is_up and time >= flags.seconds:
		_time_is_up = true
		_show_final()
		finished.emit()


func set_time(t: float) -> void:
	time = t
	_fleet.place(t)
	var hop := Track.rabbit(t)
	rabbit.transform = Transform3D(Basis(Vector3.UP, hop.heading), hop.pos)
	var order := places()
	hud.show_race(lap(order[0]), order)


func airborne(car: int) -> bool:
	return _fleet.airborne(car)


## Laps finished plus one, from 1.
func lap(car: int) -> int:
	return _fleet.lap(car)


## Car numbers, the leader first.
func places() -> Array[int]:
	return _fleet.places()


## The order the parts are added in is the order they are in the tree.
func _build_world() -> void:
	_view.build_light(self, graphics.shadows())
	sun = _view.sun
	_build_standing()
	_fleet.build(self)
	cars = _fleet.cars
	wheels = _fleet.wheels
	keys = _fleet.keys
	rabbit = _kit.instance(Props.rabbit_mesh(_kit), "Rabbit", true, self)
	_view.build_camera(self)
	camera = _view.camera


## Ground, road, ramps, pads, buildings, fence and all baked shade in one mesh; trees, bushes and bolts repeated.
func _build_standing() -> void:
	var m := Models.Mesher.new()
	Town.ground(m)
	Town.road(m)
	Town.ramps(m)
	Props.pads(m)
	Town.town(m)
	_kit.instance(m.mesh(_kit.material), "Standing", false, self)
	Town.plants(_kit, self)
	Props.bolts(_kit, self)


func _fit_camera() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	_view.fit(size)
	hud.layout(size, camera.unproject_position(Vector3.ZERO))


func _start_log() -> void:
	_log = SpeedLog.new("speed", {
		"size": Vector2i(get_viewport().get_visible_rect().size), "scale": graphics.drawing_scale(),
		"msaa": graphics.msaa(),
		# The renderer in use, which a command line or a fallback can make differ from the project setting.
		"renderer": "%s/%s" % [RenderingServer.get_current_rendering_method(),
			RenderingServer.get_current_rendering_driver_name()],
	})
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _extra() -> Dictionary:
	var extra := {"sent": stand_in.sent, "received": stand_in.received, "trip_ms": "%.3f" % stand_in.trip_ms(),
		"work_ms": flags.work_ms if rules == null else 0, "shadows": int(graphics.shadows()),
		"fps_cap": graphics.fps_cap(), "screen_hz": "%.2f" % graphics.reported_hz(),
		"upscale": graphics.upscale_field(), "drawn": _drawn(),
		"grid_ms": ("%.3f" % RulesLoad.grid_ms()) if rules != null else "0"}
	extra.merge(graphics.metalfx_fields())
	extra.merge(graphics.pacing_fields())
	return extra


## The size the 3D picture is really drawn at, as "width x height".
func _drawn() -> String:
	var size := graphics.drawn_size(get_viewport().get_visible_rect().size)
	return "%dx%d" % [size.x, size.y]


func _show_final() -> void:
	final_line = _log.finish(_extra())
	var rows := _log.screen_rows()
	rows.append("sent %d  received %d  trip %.2f ms" % [stand_in.sent, stand_in.received, stand_in.trip_ms()])
	rows.append("upscale %s, drawn %s" % [graphics.upscale_words(), _drawn()])
	rows.append(graphics.metalfx_words())
	rows.append(graphics.pacing_words())
	var result := _result(rows)
	if results != null:
		results.add(result)
	var area := SafeArea.of(get_viewport(), safe)
	hud.add_child(SpeedLog.panel(result.shown_rows(), get_viewport().get_visible_rect().size, area))
	# Over the end panel, for a finger.
	hud.move_child(_way_back, -1)


## The run with what tells it apart from another one.
func _result(rows: Array[String]) -> SpeedResult:
	var result := SpeedResult.new()
	# The start page's two row titles.
	result.title = "Speed test: race rules" if flags.rules == "rally" else "Speed test"
	result.smoother_motion = graphics.high_fps()
	result.super_resolution = graphics.upscaling()
	result.at = clock.call()
	result.rows = rows
	return result


## The way back by touch, at the top right, while the test runs and on the end panel.
func _add_back(area: Rect2) -> Button:
	var back := SpeedLog.corner_button("Back", area, 0)
	back.name = "Back_touch"
	back.pressed.connect(back_requested.emit)
	hud.add_child(back)
	return back
