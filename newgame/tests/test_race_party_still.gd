## A picture in which nobody is to be moved aside is found out cheaply: the spread is not asked and no outline is
## worked through. Every car is drawn exactly where the old way, which always asks, draws it.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const ScreenRoom := preload("res://scripts/race/race_screen_room.gd")
const Spread := preload("res://scripts/race/race_spread.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Map := preload("res://scripts/race/race_map.gd")

const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(956, 440)]
const STEP_S := 1.0 / 60.0
## Half a minute after a countdown of a few seconds: the bunched start, passes and the first ramps.
const PICTURES := 35 * 60
## Places in tiles, on loop_a: two or more tiles from each other, inside the loop and far from the screen's edges.
const APART_PLACES: Array[Vector2] = [Vector2(3.9, 6.2), Vector2(5.9, 6.2), Vector2(7.9, 6.2), Vector2(9.9, 6.2)]
## A place left of the board, off the screen: a car there is moved back though no other car is near.
const OFF_PLACE := Vector2(-6.0, 6.8)


## The spread as it is asked today, counted.
class Counted extends Spread:
	var asked := 0

	func offsets(heads: Dictionary[String, Vector2], max_step: float,
			room: Dictionary[String, Rect2] = {}) -> Dictionary[String, Vector2]:
		asked += 1
		return super(heads, max_step, room)


## The old way: the spread is asked in every picture.
class Always extends Spread:
	func rests(_heads: Dictionary[String, Vector2], _room: Dictionary[String, Rect2]) -> bool:
		return false


class Watched extends ScreenRoom:
	var outlined := 0

	func _outlined_room(id: String, most: float) -> Rect2:
		outlined += 1
		return super(id, most)


func _session() -> RaceSession:
	var options := Options.new()
	options.laps = 100
	var players: Array[RacePlayer] = []
	for i in RaceSession.MAX_PLAYERS:
		players.append(RacePlayer.new("p%d" % i, i))
	var session := RaceSession.new(options, 1, players)
	for player in players:
		session.set_away(player.id, true)
	return session


# A view as it is and one of the old way, each with a race of its own, alike.
func _pair(size: Vector2i) -> Array[PartyView]:
	var out: Array[PartyView] = [PartyView.new(), PartyView.new()]
	out[1]._screen.spread = Always.new()
	for view in out:
		await mount(view, size)
		view.show_session(_session())
	return out


func _put(view: PartyView, places: Array[Vector2]) -> void:
	for i in places.size():
		var car: RallyCar = view._session.sim.cars["p%d" % i]
		car.x = places[i].x
		car.y = places[i].y


# How many cars, wheels and keys of the two views are not exactly alike.
func _unlike(a: PartyView, b: PartyView) -> int:
	var out := 0
	for id: String in a.cars:
		out += 0 if a.cars[id].transform == b.cars[id].transform else 1
		out += 0 if a._grounds.place_of(id) == b._grounds.place_of(id) else 1
	out += 0 if a._cars._wheel_rows == b._cars._wheel_rows else 1
	out += 0 if a._cars._key_rows == b._cars._key_rows else 1
	return out


# How far the car's picture stands from the rules' place, on the ground.
func _aside(view: PartyView, id: String) -> float:
	var car: RallyCar = view._session.sim.cars[id]
	var has := Map.to_world(view._session.sim.track, car.x, car.y)
	var at := view.cars[id].position
	return Vector2(at.x - has.x, at.z - has.z).length()


func test_a_driven_race_is_drawn_bit_for_bit_as_when_the_spread_is_always_asked() -> void:
	for size in SCREENS:
		var views := await _pair(size)
		var counted := Counted.new()
		views[0]._screen.spread = counted
		var unlike := 0
		var aside := 0
		for i in PICTURES:
			for view in views:
				view._session.run_for(STEP_S)
				view.update(STEP_S)
			unlike += _unlike(views[0], views[1])
			for id: String in views[0].cars:
				aside += 1 if _aside(views[0], id) > 0.1 else 0
		eq(unlike, 0, "%s: transforms unlike the old way's" % size)
		check(aside > 100, "%s: cars seen aside: %d" % [size, aside])
		check(counted.asked > 100, "%s: pictures that asked the spread: %d" % [size, counted.asked])
		unmount()


# Cars bunch, part at once (the offsets die away bit by bit), one goes off the screen with no car near, and comes back.
func test_bunching_parting_and_leaving_the_screen_are_drawn_bit_for_bit_as_before() -> void:
	var one_point: Array[Vector2] = [APART_PLACES[0], APART_PLACES[0], APART_PLACES[0], APART_PLACES[0]]
	var one_off: Array[Vector2] = [OFF_PLACE, APART_PLACES[1], APART_PLACES[2], APART_PLACES[3]]
	for size in SCREENS:
		var views := await _pair(size)
		for places: Array[Vector2] in [one_point, APART_PLACES, one_off, APART_PLACES]:
			var unlike := 0
			for frame in 90:
				for view in views:
					_put(view, places)
					view.update(STEP_S)
				unlike += _unlike(views[0], views[1])
			eq(unlike, 0, "%s, %s: transforms unlike the old way's" % [size, places])
			if places == one_off:
				check(_aside(views[0], "p0") > 1.0, "%s: the car off the screen moved %.2f" % [size,
					_aside(views[0], "p0")])
		unmount()


func test_nothing_is_worked_out_when_nobody_is_near_anything() -> void:
	for size in SCREENS:
		var view := PartyView.new()
		var watched := Watched.new(PartyView.CAR_SCALE, PartyView.DRIVER_SCALE)
		var spread := Counted.new()
		view._screen = watched
		watched.spread = spread
		await mount(view, size)
		view.show_session(_session())
		_put(view, APART_PLACES)
		# The grid's bunched offsets die away first.
		for frame in 120:
			view.update(STEP_S)
		spread.asked = 0
		watched.outlined = 0
		for frame in 60:
			view.update(STEP_S)
		eq(spread.asked, 0, "%s: pictures that asked the spread" % size)
		eq(watched.outlined, 0, "%s: outlines worked through" % size)
		for id: String in view.cars:
			eq(_aside(view, id), 0.0, "%s: %s aside" % [size, id])
		unmount()


# APART is 0.95 head widths, and one head over another needs TALL = 1.3 times that: 1.235.
func test_heads_rest_only_when_none_is_near_enough_to_push() -> void:
	var spread := Spread.new()
	var free: Dictionary[String, Rect2] = {}
	eq(spread.rests({"a": Vector2.ZERO, "b": Vector2(0.96, 0.0)}, free), true, "0.96 widths side by side")
	eq(spread.rests({"a": Vector2.ZERO, "b": Vector2(0.94, 0.0)}, free), false, "0.94 widths side by side")
	eq(spread.rests({"a": Vector2.ZERO, "b": Vector2(0.0, 1.25)}, free), true, "1.25 widths one over the other")
	eq(spread.rests({"a": Vector2.ZERO, "b": Vector2(0.0, 1.22)}, free), false, "1.22 widths one over the other")
	eq(spread.rests({"a": Vector2.ZERO, "b": Vector2(3.0, 0.0), "c": Vector2(3.5, 0.0)}, free), false,
		"the second and third near")


func test_a_head_whose_room_has_not_its_own_place_does_not_rest() -> void:
	var spread := Spread.new()
	var heads: Dictionary[String, Vector2] = {"a": Vector2.ZERO}
	eq(spread.rests(heads, {"a": Rect2(0.1, -1.0, 1.0, 2.0)}), false, "room begins to the right")
	eq(spread.rests(heads, {"a": Rect2(-1.0, -1.0, 2.0, 0.9)}), false, "room ends below")
	eq(spread.rests(heads, {"a": Rect2(0.0, -1.0, 1.0, 2.0)}), true, "room begins at the place")


# Two heads at one point stand aside; parted, each keeps a shrinking offset for some pictures.
func test_heads_do_not_rest_while_an_offset_is_left_over() -> void:
	var spread := Spread.new()
	spread.offsets({"a": Vector2.ZERO, "b": Vector2.ZERO}, INF)
	var parted: Dictionary[String, Vector2] = {"a": Vector2.ZERO, "b": Vector2(3.0, 0.0)}
	eq(spread.rests(parted, {}), false, "just parted")
	spread.offsets(parted, INF)
	spread.offsets(parted, INF)
	for i in 200:
		spread.offsets(parted, INF)
	eq(spread.rests(parted, {}), true, "long after parting")
