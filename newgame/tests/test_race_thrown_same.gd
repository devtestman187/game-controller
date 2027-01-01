## What the cars throw and leave behind them is as it was before dirt and drift became one machine: each bit's place,
## size, turn and strength, in the order it is drawn. Recorded from the scripts at a8f3ccc6e into
## tests/fixtures/thrown.json. Cars are told by hand what they do and the race's clock is moved by hand.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const FIXTURE := "res://tests/fixtures/thrown.json"
const SIZE := Vector2i(1280, 720)
const ANIMALS: Array[String] = ["lion", "elephant", "bunny", "bear"]
const DRAWS: Array[String] = ["Clods", "Dust", "WheelMarks", "Leaves", "SkidMarks", "DriftSmoke", "BlueSparks",
	"OrangeSparks", "Flames"]
const STEP_S := 1.0 / 60.0
const TILES_PER_S := 1.4
## The cars change what they do after this many pictures.
const PART_PICTURES := 15
## A late picture, which makes up for only part of its time.
const LATE_PICTURE := 20
const LATE_S := 0.3
## A car is put far away here and leaves no mark on the way.
const LEAP_PICTURE := 40
const WALL_PICTURE := 36
## Just after the late picture, with every draw in use, and while all goes out.
const MOMENTS: Array[int] = [21, 44, 75]
const PICTURES := 76


static func session() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	var players: Array[RacePlayer] = []
	for i in ANIMALS.size():
		players.append(RacePlayer.new("p%d" % i, i, "", ANIMALS[i]))
	return RaceSession.new(options, 1, players)


## Before picture `n`: one car on the grass, one in a drift of level 1, one of level 2 with a boost, and one that drifts
## on the grass; they take turns, and in the last part all only drive.
static func tell(race: RaceSession, n: int) -> void:
	race.sim.time_s += LATE_S if n == LATE_PICTURE else STEP_S
	var part := n / PART_PICTURES
	for i in ANIMALS.size():
		var car: RallyCar = race.sim.cars["p%d" % i]
		var does := (i + part) % ANIMALS.size() if part < ANIMALS.size() else -1
		var grass := does == 0 or does == 3
		car.edges.grass_side = 1.0 if grass else 0.0
		car.edges._grass_left_s = 0.2 if grass else 0.0
		car._drift_dir = Steer.Kind.RIGHT if does > 0 else Steer.Kind.NONE
		car._drift_s = 1.5 if does == 2 else 0.5 if does > 0 else 0.0
		car.boost_remaining = 0.1 if does == 2 else 0.0
		car.x += cos(car.heading) * TILES_PER_S * STEP_S
		car.y += sin(car.heading) * TILES_PER_S * STEP_S
		if n == WALL_PICTURE and i == 1:
			car.edges.wall_hits += 1
			car.edges.wall_hit_x = car.x
			car.edges.wall_hit_y = car.y
			car.edges.wall_hit_side = 1.0
		if n == LEAP_PICTURE and i == 2:
			car.x += 2.0


## What is drawn of it: the numbers of every place shown, in their order.
static func drawn(view: View, draw: String) -> PackedFloat32Array:
	var many := view.find_child(draw, true, false) as MultiMeshInstance3D
	if not many.visible:
		return PackedFloat32Array()
	var numbers := 16 if many.multimesh.use_colors else 12
	return many.multimesh.buffer.slice(0, many.multimesh.visible_instance_count * numbers)


func test_every_bit_is_where_it_was_and_in_its_order() -> void:
	var held: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var view := View.new()
	await mount(view, SIZE)
	var race := session()
	view.show_session(race)
	for n in PICTURES:
		tell(race, n)
		view.update(STEP_S)
		if not MOMENTS.has(n):
			continue
		for draw in DRAWS:
			var text: String = held["%s %d" % [draw, n]]
			var want := PackedFloat32Array() if text == "" else Marshalls.base64_to_raw(text).to_float32_array()
			var got := drawn(view, draw)
			eq(got.size(), want.size(), "%s in picture %d: numbers" % [draw, n])
			check(got == want, "%s in picture %d: not as it was" % [draw, n])
	for draw in DRAWS:
		check(MOMENTS.any(func(n: int) -> bool: return held["%s %d" % [draw, n]] != ""), "%s was never out" % draw)
