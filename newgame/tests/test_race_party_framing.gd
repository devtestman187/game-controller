## The big screen's framing of a party race: the loop is large and stands low, so that the free room is above it, where
## heads stick up; and a car with its driver and hat is wholly on the screen wherever it is, bunched or in a jump.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(956, 440)]
## The loop is at least this share of the screen's height.
const LOOP_SHARE := 0.78
## The free room under the loop, as shares of the height.
const BELOW_LEAST := 0.02
const BELOW_MOST := 0.03
## At least this share of the height stays free above every car.
const ABOVE := 0.015
## Half a road, in tiles: as far from the middle as the rules let a car's middle get.
const EDGE := 1.0
## A car's picture held on the screen stands at most one tile (3.2 units) from where the rules have the car.
const HELD_MOST := 3.2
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


# Every point of the car as drawn: its body, its driver with their hat and the disc under it.
func _drawn(view: View, id: String) -> PackedVector3Array:
	var body := view.cars[id] as MeshInstance3D
	var out := PackedVector3Array()
	for part: MeshInstance3D in [body, body.get_node("Driver"), view.find_child(id + "Shadow", true, false)]:
		var whole := part.global_transform
		var points: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in points:
			out.append(whole * p)
	return out


# What is wrong with where the car stands on the screen; empty when all of it is on, with the room above.
func _fault(view: View, id: String, size: Vector2i) -> String:
	var box := Rect2(view.camera.unproject_position(_drawn(view, id)[0]), Vector2.ZERO)
	for p in _drawn(view, id):
		box = box.expand(view.camera.unproject_position(p))
	if box.position.y < ABOVE * size.y:
		return "%.3f of the height free above" % (box.position.y / size.y)
	if box.position.x < 0.0 or box.end.x > size.x or box.end.y > size.y:
		return "cut at %s" % box
	return ""


# Tile (7, 7) is the world's middle and a tile is 3.2 units.
func _aside(view: View, session: RaceSession, id: String) -> float:
	var car: RallyCar = session.sim.cars[id]
	var at := view.cars[id].position
	return Vector2(at.x - (car.x - 7.0) * 3.2, at.z - (car.y - 7.0) * 3.2).length()


func test_the_loop_is_large_and_stands_just_over_the_lower_edge() -> void:
	for size in SCREENS:
		var session := _session()
		var view := await _view(session, size)
		var track := session.sim.track
		var top := INF
		var bottom := -INF
		for i in 400:
			for side: float in [-EDGE, EDGE]:
				var p := track.point_beside(track.length() * i / 400.0, side)
				var y := view.camera.unproject_position(Vector3((p.x - 7.0) * 3.2, 0.0, (p.y - 7.0) * 3.2)).y
				top = minf(top, y)
				bottom = maxf(bottom, y)
		var share := (bottom - top) / size.y
		var below := (size.y - bottom) / size.y
		check(share >= LOOP_SHARE, "%s: the loop is %.3f of the height, want %.2f" % [size, share, LOOP_SHARE])
		check(below >= BELOW_LEAST and below <= BELOW_MOST, "%s: %.3f free under the loop, want %.2f to %.2f" % [size,
			below, BELOW_LEAST, BELOW_MOST])
		unmount()


func test_a_car_anywhere_on_the_road_is_wholly_on_the_screen() -> void:
	for size in SCREENS:
		var session := _session()
		var view := await _view(session, size)
		var faults: Array[String] = []
		var held := 0.0
		# Four cars a quarter of the loop apart, so that none is drawn aside for another; each quarter is 9 tiles.
		for step in 36:
			for lateral: float in [-EDGE, 0.0, EDGE]:
				for i in 4:
					_put(session, "s%d" % i, 9.0 * i + 0.25 * step, lateral, PI / 2.0 * (step % 4))
				view.update(100.0)
				for i in 4:
					var fault := _fault(view, "s%d" % i, size)
					if fault != "":
						faults.append("s%d at %.2f, %.0f: %s" % [i, 9.0 * i + 0.25 * step, lateral, fault])
					held = maxf(held, _aside(view, session, "s%d" % i))
		check(faults.is_empty(), "%s: %d faults, first %s" % [size, faults.size(), faults.slice(0, 3)])
		check(held <= HELD_MOST, "%s: a picture was held %.2f units from its car" % [size, held])
		unmount()


func test_a_jumping_car_is_wholly_on_the_screen() -> void:
	for size in SCREENS:
		var session := _session()
		var view := await _view(session, size)
		var faults: Array[String] = []
		for lip in LIPS:
			for length in JUMPS:
				for tenth in 10:
					for lateral: float in [-EDGE, EDGE]:
						var flown := length * tenth / 10.0
						_put(session, "s0", lip + flown, lateral)
						(session.sim.cars["s0"] as RallyCar).take_off(length, flown)
						view.update(100.0)
						var fault := _fault(view, "s0", size)
						if fault != "":
							faults.append("lip %.1f, %.1f of %.1f, %.0f: %s" % [lip, flown, length, lateral, fault])
		check(faults.is_empty(), "%s: %d faults, first %s" % [size, faults.size(), faults.slice(0, 3)])
		unmount()


# Bunched cars are drawn aside, which must not carry one off: four at one point, and four in a short queue, all round
# both sides of the road.
func test_bunched_cars_are_wholly_on_the_screen() -> void:
	for size in SCREENS:
		var session := _session()
		var view := await _view(session, size)
		var faults: Array[String] = []
		for spot in 36:
			for lateral: float in [-EDGE, EDGE]:
				for apart: float in [0.0, 0.3]:
					for i in 4:
						_put(session, "s%d" % i, spot + apart * i, lateral)
					for frame in 20:
						view.update(0.1)
					for i in 4:
						var fault := _fault(view, "s%d" % i, size)
						if fault != "":
							faults.append("s%d at %d, %.0f, %.1f apart: %s" % [i, spot, lateral, apart, fault])
		check(faults.is_empty(), "%s: %d faults, first %s" % [size, faults.size(), faults.slice(0, 3)])
		unmount()
