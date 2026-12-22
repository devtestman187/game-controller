## The big screen's camera on a party race: wherever a car is on the track, on a ramp, in a jump or drawn aside in a
## bunch, all of it stays clear of the screen's edges, which many TVs cut off.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(956, 440)]
## Many TVs cut up to this share of the height off each edge.
const MARGIN := 0.05
## The cars are as big as they can be: the one that comes closest to an edge comes this close, as a share of the
## height. The room over the margin is for headings and places between those tried here.
const CLOSEST := 0.065
## Half a road, in tiles: as far from the middle as the rules let a car's middle get.
const EDGE := 1.0
## The two ramps' lips, along the loop in tiles, and the jump lengths the settings allow.
const LIPS: Array[float] = [32.8, 2.9]
const JUMPS: Array[float] = [0.5, 1.0, 2.0]


func _session() -> RaceSession:
	var players: Array[RacePlayer] = []
	for color in 4:
		players.append(RacePlayer.new("s%d" % color, color))
	return RaceSession.new(Options.new(), 1, players)


func _view(session: RaceSession, size: Vector2i) -> View:
	var view := View.new()
	await mount(view, size)
	view.show_session(session)
	return view


func _put(session: RaceSession, id: String, progress: float, lateral: float, turn := 0.0) -> void:
	var p := session.sim.track.point_beside(progress, lateral)
	var t := session.sim.track.tangent_at(progress)
	var car: RallyCar = session.sim.cars[id]
	car.land()
	car.x = p.x
	car.y = p.y
	car.heading = atan2(t.y, t.x) + turn


# Every point of the car as drawn: its body, its driver with their hat and the disc under it. (The wheels stand over
# the disc; the headless renderer keeps no places for them.)
func _drawn(view: View, id: String) -> PackedVector3Array:
	var body := view.cars[id] as MeshInstance3D
	var out := PackedVector3Array()
	for part: MeshInstance3D in [body, body.get_node("Driver"), view.find_child(id + "Shadow", true, false)]:
		var whole := part.global_transform
		var points: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in points:
			out.append(whole * p)
	return out


# The least room between the car and a screen edge, as a share of the screen's height; negative when off the screen.
func _room(view: View, id: String, size: Vector2i) -> float:
	var least := INF
	for p in _drawn(view, id):
		var at := view.camera.unproject_position(p)
		least = minf(least, minf(minf(at.x, size.x - at.x), minf(at.y, size.y - at.y)))
	return least / size.y


func test_a_car_anywhere_on_the_road_keeps_clear_of_the_edges_and_comes_close_to_them() -> void:
	for size in SCREENS:
		var session := _session()
		var view := await _view(session, size)
		var worst := INF
		var where := ""
		# Four cars a quarter of the loop apart, so that none is drawn aside; each quarter is 9 tiles.
		for step in 36:
			for lateral: float in [-EDGE, EDGE]:
				for i in 4:
					_put(session, "s%d" % i, 9.0 * i + 0.25 * step, lateral, PI / 2.0 * (step % 4))
				view.update(100.0)
				for i in 4:
					var room := _room(view, "s%d" % i, size)
					if room < worst:
						worst = room
						where = "s%d at %.2f, %.0f" % [i, 9.0 * i + 0.25 * step, lateral]
		check(worst >= MARGIN, "%s: %s comes %.3f of the height from an edge, want %.2f" % [size, where, worst, MARGIN])
		check(worst <= CLOSEST, "%s: no car comes closer than %.3f, so the cars could be bigger" % [size, worst])
		unmount()


func test_a_jumping_car_keeps_clear_of_the_edges() -> void:
	for size in SCREENS:
		var session := _session()
		var view := await _view(session, size)
		var worst := INF
		var where := ""
		for lip in LIPS:
			for length in JUMPS:
				for tenth in 10:
					for lateral: float in [-EDGE, EDGE]:
						var flown := length * tenth / 10.0
						_put(session, "s0", lip + flown, lateral)
						(session.sim.cars["s0"] as RallyCar).take_off(length, flown)
						view.update(100.0)
						var room := _room(view, "s0", size)
						if room < worst:
							worst = room
							where = "lip %.1f, %.1f of %.1f tiles, %.0f" % [lip, flown, length, lateral]
		check(worst >= MARGIN, "%s: %s comes %.3f of the height from an edge, want %.2f" % [size, where, worst, MARGIN])
		unmount()


# Bunched cars are drawn aside, which must not carry one over the margin: four at one point, and four in a short queue,
# all round both sides of the road.
func test_bunched_cars_keep_clear_of_the_edges() -> void:
	for size in SCREENS:
		var session := _session()
		var view := await _view(session, size)
		var worst := INF
		var where := ""
		for spot in 36:
			for lateral: float in [-EDGE, EDGE]:
				for apart: float in [0.0, 0.3]:
					for i in 4:
						_put(session, "s%d" % i, spot + apart * i, lateral)
					for frame in 20:
						view.update(0.1)
					for i in 4:
						var room := _room(view, "s%d" % i, size)
						if room < worst:
							worst = room
							where = "s%d at %d, %.0f, %.1f apart" % [i, spot, lateral, apart]
		check(worst >= MARGIN, "%s: %s comes %.3f of the height from an edge, want %.2f" % [size, where, worst, MARGIN])
		unmount()
