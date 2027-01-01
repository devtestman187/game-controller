## Dust, clods, smoke and sparks come off each vehicle's own back wheels.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const SIZE := Vector2i(1920, 1080)
const STEP_S := 1.0 / 60.0
## A transform's twelve numbers and a color's four.
const NUMBERS := 16
## By animal, from V2's table: the right rear wheel's (x, radius, z). A radius is 0.55 times the vehicle's share:
## lion 0.95, elephant 1.75, bunny 1.15, bear 0.86.
const ANIMALS: Array[String] = ["lion", "elephant", "bunny", "bear"]
const REAR: Array[Vector3] = [Vector3(0.76, 0.5225, 1.25), Vector3(0.91, 0.9625, 0.98),
	Vector3(0.85, 0.6325, 1.15), Vector3(0.97, 0.473, 1.5)]
## A bit starts this high, and this far ahead of the wheel's hind edge: dirt 0.25, smoke and sparks 0.1.
const THROWN_UP := 0.25
const DIRT_SHORT := 0.25
const DRIFT_SHORT := 0.1


func _session() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	var players: Array[RacePlayer] = []
	for i in ANIMALS.size():
		players.append(RacePlayer.new("p%d" % i, i, "", ANIMALS[i]))
	return RaceSession.new(options, 1, players)


# One picture of a new race in which only car `i` does what `told` makes it do: every bit out was just thrown.
func _thrown(view: View, i: int, told: Callable) -> void:
	var session := _session()
	view.show_session(session)
	told.call(session.sim.cars["p%d" % i])
	session.sim.time_s += STEP_S
	view.update(STEP_S)


func _at_own_wheel(view: View, i: int, pool: String, short: float) -> void:
	var many := view.find_child(pool, true, false) as MultiMeshInstance3D
	var out := many.multimesh.visible_instance_count if many.visible else 0
	check(out > 0, "%s: no %s" % [ANIMALS[i], pool])
	var car := view.cars["p%d" % i]
	var buffer := many.multimesh.buffer
	var back := REAR[i].z + REAR[i].y - short
	for k in out:
		var at := Vector3(buffer[k * NUMBERS + 3], buffer[k * NUMBERS + 7], buffer[k * NUMBERS + 11])
		var left := car.transform * Vector3(-REAR[i].x, THROWN_UP, back)
		var right := car.transform * Vector3(REAR[i].x, THROWN_UP, back)
		check(minf(at.distance_to(left), at.distance_to(right)) < 0.01,
			"%s: %s at %s, the wheels throw at %s and %s" % [ANIMALS[i], pool, at, left, right])


func test_clods_and_dust_come_off_each_vehicle_s_own_wheels() -> void:
	var view := View.new()
	await mount(view, SIZE)
	var on_grass := func(car: RallyCar) -> void:
		car.edges.grass_side = 1.0
		car.edges._grass_left_s = 0.2
	for i in ANIMALS.size():
		_thrown(view, i, on_grass)
		_at_own_wheel(view, i, "Clods", DIRT_SHORT)
		_at_own_wheel(view, i, "Dust", DIRT_SHORT)


func test_smoke_and_sparks_come_off_each_vehicle_s_own_wheels() -> void:
	var view := View.new()
	await mount(view, SIZE)
	# A drift this long is at the second level, which throws the orange stars.
	var drifting := func(car: RallyCar) -> void:
		car._drift_dir = Steer.Kind.RIGHT
		car._drift_s = 5.0
	for i in ANIMALS.size():
		_thrown(view, i, drifting)
		_at_own_wheel(view, i, "DriftSmoke", DRIFT_SHORT)
		_at_own_wheel(view, i, "OrangeSparks", DRIFT_SHORT)
