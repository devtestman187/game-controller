## A real window run of the race's world that prints one line of the engine's frame counts at 1920x1080, the most seen
## over the start grid and three staged moments. With "-- --shots=<folder>" it saves pictures of the moments instead.
## godot --path newgame --script res://tests/measure_race.gd [-- --shots=<folder>]
extends SceneTree

const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const COUNT_SIZE := Vector2i(1920, 1080)
const SHOT_SIZES: Array[Vector2i] = [Vector2i(956, 440), Vector2i(1280, 800)]
const MOMENTS: Array[String] = ["grid", "corner", "air", "rabbit"]
## The player's progress and tiles right of the middle at each moment after the grid.
const PLACES: Dictionary[String, Vector2] = {"corner": Vector2(0.6, 0.2), "air": Vector2(33.2, -0.5),
	"rabbit": Vector2(31.2, 0.3)}
## The computer cars stand this far ahead of the player and to these sides.
const OTHERS: Array[Vector2] = [Vector2(1.6, -0.5), Vector2(2.4, 0.4), Vector2(3.4, -0.3)]


func _initialize() -> void:
	create_timer(30.0).timeout.connect(quit.bind(1))
	_run.call_deferred()


func _run() -> void:
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
	var sizes: Array[Vector2i] = [COUNT_SIZE]
	if shots != "":
		sizes = SHOT_SIZES
	var draws := 0
	var prims := 0
	for size in sizes:
		var view := SubViewport.new()
		view.size = size
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_2X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var world := RaceWorld.new()
		view.add_child(world)
		root.add_child(view)
		for moment in MOMENTS:
			_stage(world, moment)
			for i in 4:
				await RenderingServer.frame_post_draw
			draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			prims = maxi(prims, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			if shots != "":
				view.get_texture().get_image().save_png("%s/race-%s-%dx%d.png" % [shots, moment, size.x, size.y])
		view.queue_free()
	print("MEASURE draws=%d prims=%d renderer=%s" % [draws, prims, RenderingServer.get_current_rendering_method()])
	quit(0)


func _stage(world: RaceWorld, moment: String) -> void:
	var session := RaceSession.new(Options.new(), 1)
	if moment != "grid":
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
	# A new session's time may be earlier than the last, and then the camera starts anew; else this forces it.
	session.sim.time_s -= 1000.0
	world.update(session)
	session.sim.time_s += 1000.0
	world.update(session)


func _put(session: RaceSession, id: String, at: Vector2) -> void:
	var track := session.sim.track
	var car: RallyCar = session.sim.cars[id]
	var p := track.point_beside(at.x, at.y)
	var t := track.tangent_at(at.x)
	car.x = p.x
	car.y = p.y
	car.heading = atan2(t.y, t.x)
