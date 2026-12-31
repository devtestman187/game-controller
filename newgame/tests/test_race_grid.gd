## The starting grid: a white box for each of a race's four places on the wide loop, behind the checkered line.
extends "res://tests/case.gd"

const Kit := preload("res://scripts/speed_kit.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyContact := preload("res://scripts/rally/rally_contact.gd")
const Map := preload("res://scripts/race/race_map.gd")

const FOUR: Array[String] = ["a", "b", "c", "d"]
## The boxes lie over the road at this height; the road's dashes at the other.
const BOX_HIGH := 0.064
const DASH_HIGH := 0.06
## The checkered line is two squares of an eighth of the 2-tile road: it reaches 0.25 behind progress 0.
const LINE_BACK := 0.25
## A car is drawn 1.33 tiles long.
const HALF_CAR := 0.665


func _race(track_id := "loop_b") -> RaceSession:
	var players: Array[RacePlayer] = []
	for i in 4:
		players.append(RacePlayer.new(FOUR[i], i))
	var options := Options.new()
	options.track_id = track_id
	return RaceSession.new(options, 7, players, {"a": 4.0, "b": 3.0, "c": 2.0, "d": 1.0})


# The white points of the race's road meshes at one height, as (progress from the line, lateral).
func _white(track: RallyTrack, high: float) -> Array[Vector2]:
	var root := Node3D.new()
	Scenery.new(Kit.new(), track).build(root)
	var out: Array[Vector2] = []
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var arrays := (node as MeshInstance3D).mesh.surface_get_arrays(0)
		if arrays[Mesh.ARRAY_COLOR] == null:
			continue
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in points.size():
			if absf(points[i].y - high) > 0.0005 or colors[i].to_html(false) != Kit.WHITE.to_html(false):
				continue
			var spot := Vector2(points[i].x, points[i].z) / Map.UNITS_PER_TILE + Vector2(track.board_tiles) * 0.5
			var at := track.nearest_progress(spot.x, spot.y)
			out.append(Vector2(at - track.length() if at > track.length() / 2.0 else at,
				track.lateral_offset(spot.x, spot.y)))
	root.free()
	return out


# The box points around one car: its own lane, from 0.6 behind its middle to its bar.
func _box_of(points: Array[Vector2], car: Vector2) -> Array[Vector2]:
	return points.filter(func(p: Vector2) -> bool: return absf(p.y - car.y) < 0.55 and p.x > car.x and p.x < car.x + 0.85)


func _where(race: RaceSession, id: String) -> Vector2:
	var car: RallyCar = race.sim.cars[id]
	return Vector2(car.race_distance(race.sim.track), race.sim.track.lateral_offset(car.x, car.y))


# The front car 0.55 + about 0.5 behind the line, then 1.07 a row (less than the 1.2 before), so the last one is still
# where the road is straight.
func test_the_grid_stands_behind_the_line_on_the_straight() -> void:
	var race := _race()
	for i in 4:
		var got := _where(race, FOUR[i])
		var want := Vector2(-(1.02 + 1.07 * i), -0.55 if i % 2 == 0 else 0.55)
		check(got.distance_to(want) < 0.01, "car %s at %s, want %s" % [FOUR[i], got, want])


func test_every_car_stands_straight_and_touches_no_other() -> void:
	var race := _race()
	for id in FOUR:
		var car: RallyCar = race.sim.cars[id]
		check(absf(rad_to_deg(angle_difference(car.heading, -PI / 2.0))) < 1.0,
			"car %s heads %.2f deg" % [id, rad_to_deg(car.heading)])
	for i in 4:
		for j in range(i + 1, 4):
			check(RallyContact.touch(race.sim.cars[FOUR[i]], race.sim.cars[FOUR[j]], 1.0) == null,
				"cars %d and %d touch" % [i, j])


func test_each_car_has_a_box_open_at_the_back_with_its_bar_ahead_of_the_nose() -> void:
	var race := _race()
	var points := _white(race.sim.track, BOX_HIGH)
	for id in FOUR:
		var car := _where(race, id)
		var box := _box_of(points, car)
		check(not box.is_empty(), "car %s has a box" % id)
		if box.is_empty():
			continue
		var front: float = box.map(func(p: Vector2) -> float: return p.x).max()
		var back: float = box.map(func(p: Vector2) -> float: return p.x).min()
		check(front - 0.07 > car.x + HALF_CAR, "car %s: the bar at %.3f is not ahead of the nose" % [id, front])
		check(front <= -LINE_BACK, "car %s: the box reaches %.3f, on the line" % [id, front])
		check(front - back > 0.4, "car %s: sides %.3f long" % [id, front - back])
		# The back is open: at the back end there are only the two sides, none within 0.3 of the middle.
		for p in box:
			check(p.x > back + 0.01 or absf(p.y - car.y) > 0.3, "car %s: a bar at the back, %s" % [id, p])


func test_boxes_are_straight_on_the_road_and_apart() -> void:
	var race := _race()
	var points := _white(race.sim.track, BOX_HIGH)
	check(points.size() == 4 * 3 * 6, "three strips a box: %d points" % points.size())
	for p in points:
		check(absf(p.y) <= 1.001, "a box point %s is off the road" % p)
	for i in 3:
		var ahead := _box_of(points, _where(race, FOUR[i]))
		var behind := _box_of(points, _where(race, FOUR[i + 1]))
		if ahead.is_empty() or behind.is_empty():
			check(false, "no boxes %d and %d" % [i, i + 1])
			continue
		var from: float = ahead.map(func(p: Vector2) -> float: return p.x).min()
		var to: float = behind.map(func(p: Vector2) -> float: return p.x).max()
		check(from > to + 0.2, "boxes %d and %d are %.3f apart" % [i, i + 1, from - to])


func test_the_middle_dashes_stop_inside_the_grid() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var dashes := _white(track, DASH_HIGH)
	check(dashes.size() > 100, "dashes elsewhere: %d" % dashes.size())
	var inside := dashes.filter(func(p: Vector2) -> bool: return p.x > -3.9 and p.x < -0.01)
	eq(inside.size(), 0, "dash points in the grid")


func test_loop_a_has_no_boxes() -> void:
	eq(_white(RallyTrack.by_id("loop_a"), BOX_HIGH).size(), 0, "box points")
