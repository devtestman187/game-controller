## A real window run of the whole race page that prints the engine's frame counts at 1920x1080, the most seen over the
## start card, three staged moments, "Last call!" and the places, and what the rules and three drivers cost a picture
## over a real race. With "-- --shots=<folder>" it saves pictures of the moments at two sizes instead.
## godot --path newgame --script res://tests/measure_race.gd [-- --shots=<folder>]
extends SceneTree

const RaceScene := preload("res://scripts/race/race_scene.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")

const COUNT_SIZE := Vector2i(1920, 1080)
const SHOT_SIZES: Array[Vector2i] = [Vector2i(956, 440), Vector2i(1280, 800)]
const PICTURE_S := 1.0 / 60.0
## The player's progress and tiles right of the middle at each staged moment.
const PLACES: Dictionary[String, Vector2] = {"corner": Vector2(0.6, 0.2), "air": Vector2(33.2, -0.5),
	"rabbit": Vector2(31.2, 0.3)}
## The computer cars stand this far ahead of the player and to these sides.
const OTHERS: Array[Vector2] = [Vector2(1.6, -0.5), Vector2(2.4, 0.4), Vector2(3.4, -0.3)]

var _shots := ""
var _draws := 0
var _prims := 0
var _rules_ms: Array[float] = []


func _initialize() -> void:
	create_timer(90.0).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.substr(8)
	var sizes: Array[Vector2i] = [COUNT_SIZE]
	if _shots != "":
		sizes = SHOT_SIZES
	for size in sizes:
		await _at_size(size)
	var cost := SpeedLog.stats(_rules_ms)
	print("MEASURE draws=%d prims=%d renderer=%s" % [_draws, _prims, RenderingServer.get_current_rendering_method()])
	print("MEASURE rules_and_drivers pictures=%d avg_ms=%.3f p95_ms=%.3f max_ms=%.3f" % [cost.frames, cost.avg_ms,
		cost.p95_ms, cost.max_ms])
	quit(0)


func _at_size(size: Vector2i) -> void:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var scene := RaceScene.new()
	scene.graphics = Graphics.new(FakeFile.new())
	view.add_child(scene)
	root.add_child(view)
	# The race moves only when this script says so.
	scene.set_process(false)
	await _picture(view, "start")
	for moment: String in PLACES:
		scene.start_race()
		_stage(scene, moment)
		await _picture(view, moment)
		scene.show_start()
	await _race_to_the_end(view, scene)
	view.queue_free()


## One lap, so that the last call and the places come from a real race.
func _race_to_the_end(view: SubViewport, scene: RaceScene) -> void:
	var options := Options.new()
	options.laps = 1
	scene.use_options(options)
	scene.start_race()
	var called := false
	while scene.phase == RaceScene.Phase.RACE:
		var from := Time.get_ticks_usec()
		scene.session.advance(PICTURE_S, Steer.Kind.NONE)
		_rules_ms.append((Time.get_ticks_usec() - from) / 1000.0)
		# The scene draws what the session did; the HUD is told the picture's time, so that "Go!" leaves.
		scene.advance(0.0)
		scene.hud.refresh(scene.session, Steer.Kind.NONE, PICTURE_S)
		if not called and scene.session.last_call_left_s() > 0.0:
			called = true
			await _picture(view, "lastcall")
	await _picture(view, "places")


func _picture(view: SubViewport, moment: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	_draws = maxi(_draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_prims = maxi(_prims, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	if _shots != "":
		view.get_texture().get_image().save_png("%s/page-%s-%dx%d.png" % [_shots, moment, view.size.x, view.size.y])


func _stage(scene: RaceScene, moment: String) -> void:
	var session := scene.session
	# Past the countdown, so that no number stands over the road.
	while session.countdown_left_s() > 0.0:
		session.advance(0.1, Steer.Kind.NONE)
	var at := PLACES[moment]
	_put(session, RaceSession.PLAYER_ID, at)
	for i in OTHERS.size():
		# Beside the rabbit they stand past it, out of its way in the picture.
		var past := 4.0 if moment == "rabbit" else 0.0
		_put(session, "cpu%d" % (i + 1), Vector2(at.x + past + OTHERS[i].x, OTHERS[i].y))
	if moment == "air":
		(session.sim.cars[RaceSession.PLAYER_ID] as RallyCar).take_off(1.0, 0.5)
	if moment == "rabbit":
		# Halfway across the road.
		session.sim.world.rabbit.first_start_s = 5.0
		session.sim.time_s = 5.3
	# A time that went back starts the camera anew, with no easing from the last moment.
	session.sim.time_s -= 1000.0
	scene.world.update(session)
	session.sim.time_s += 1000.0
	scene.world.update(session)
	# The first call shows "Go!", the second is long enough that it has left.
	for i in 2:
		scene.hud.refresh(session, Steer.Kind.NONE, 2.0)


func _put(session: RaceSession, id: String, at: Vector2) -> void:
	var track := session.sim.track
	var car: RallyCar = session.sim.cars[id]
	var p := track.point_beside(at.x, at.y)
	var t := track.tangent_at(at.x)
	car.x = p.x
	car.y = p.y
	car.heading = atan2(t.y, t.x)
