extends "res://tests/case.gd"
## What the race does anew each picture: only what has changed.

const FakeRace := preload("res://tests/fake_race.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Hud := preload("res://scripts/race/race_hud.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceLog := preload("res://scripts/race/race_log.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const RallyCarItems := preload("res://scripts/rally/rally_car_items.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const SCREEN := Vector2i(844, 390)
const PICTURE_S := 1.0 / 60.0


## Counts how often the standings are asked for.
class CountedRace extends "res://tests/fake_race.gd":
	var rankings := 0

	func places() -> Array[String]:
		rankings += 1
		return order


## Counts how often the drawn size is worked out, which the log's extra fields need.
class CountedGraphics extends "res://scripts/graphics.gd":
	var sizes := 0

	func drawn_size(size: Vector2) -> Vector2i:
		sizes += 1
		return super(size)


func test_the_standings_are_asked_for_at_most_10_times_a_second() -> void:
	var race := CountedRace.new(Options.new(), 1)
	var hud := Hud.new()
	await mount(hud, SCREEN)
	# One second of pictures: 10 askings at 0.1 s apart.
	for i in 60:
		hud.refresh(race, Steer.Kind.NONE, PICTURE_S)
	check(race.rankings >= 9 and race.rankings <= 10, "askings in 1 s: %d" % race.rankings)
	eq(hud.place_chip.label.text, "4th of 4", "place")
	race.order = ["you", "cpu1", "cpu2", "cpu3"]
	# 7 pictures are 0.117 s: the new place is up by then.
	for i in 7:
		hud.refresh(race, Steer.Kind.NONE, PICTURE_S)
	eq(hud.place_chip.label.text, "1st of 4", "place a moment later")
	var next := CountedRace.new(Options.new(), 2)
	hud.refresh(next, Steer.Kind.NONE, PICTURE_S)
	eq(hud.place_chip.label.text, "4th of 4", "a new race shows its place at once")
	unmount()


func test_the_maps_line_is_drawn_once_per_size() -> void:
	var race := FakeRace.new(Options.new(), 1)
	var hud := Hud.new()
	await mount(hud, SCREEN)
	hud.lay_out(Rect2(0, 0, 844, 390))
	hud.refresh(race, Steer.Kind.NONE, PICTURE_S)
	await settle()
	var drawn := [0]
	hud.map.draw.connect(func() -> void: drawn[0] += 1)
	var car: RallyCar = race.sim.cars["you"]
	for i in 5:
		car.x += 0.2
		hud.refresh(race, Steer.Kind.NONE, PICTURE_S)
		await settle()
	eq(drawn[0], 0, "the line drawn again while the cars move")
	# The dot still follows: the board is 18 by 12 tiles, the map 0.3 of 390 = 117 px tall and 175.5 wide. It keeps 10 px
	# off each side (the player's 14 px dot less the card's 4 px margin), so 97 px hold the 12 tiles and the 18 tiles,
	# 145.5 px, start (175.5 - 145.5) / 2 = 15 px in.
	var want := Vector2(15.0, 10.0) + Vector2(car.x, car.y) / 12.0 * 97.0
	check(hud.map.dot_at("you").distance_to(want) < 0.01, "dot at %s, want %s" % [hud.map.dot_at("you"), want])
	hud.lay_out(Rect2(0, 0, 1280, 800))
	await settle()
	eq(drawn[0], 1, "drawn once for the new size")
	unmount()


func test_the_taken_items_are_sorted_only_when_they_change() -> void:
	var race := RaceSession.new(Options.new(), 1)
	var items: RallyCarItems = race.sim.car_items["you"]
	var bolts: Array[int] = []
	for i in race.sim.track.items.size():
		if race.sim.track.items[i].kind == ItemSpec.Kind.BOLT:
			bolts.append(i)
	items._take_bolt(bolts[1])
	var one := items.taken_items()
	eq(one, [bolts[1]] as Array[int], "one bolt")
	check(is_same(one, items.taken_items()), "the same list while nothing is taken")
	items._take_bolt(bolts[0])
	eq(items.taken_items(), [bolts[0], bolts[1]] as Array[int], "sorted after a second")
	eq(one, [bolts[1]] as Array[int], "a list handed out earlier keeps what it had")
	items.lap_started()
	eq(items.taken_items(), [] as Array[int], "a new lap")


func test_the_logs_extra_fields_are_made_only_for_a_line() -> void:
	var view := SubViewport.new()
	view.size = SCREEN
	tree.root.add_child(view)
	var graphics := CountedGraphics.new(FakeFile.new())
	var race_log := RaceLog.new(view, graphics)
	# Far under the 15 s a first line needs.
	for i in 20:
		race_log.frame(1.0)
	eq(graphics.sizes, 0, "made for pictures with no line")
	race_log.finish()
	eq(graphics.sizes, 1, "made for the final line")
	race_log.close()
	view.free()


# The first 5 s are left out; a window is 10 s.
func test_a_speed_line_is_due_when_the_window_fills() -> void:
	var fresh := SpeedLog.new("t", {})
	check(not fresh.line_due(20000.0), "a picture that starts in the skipped time is not counted")
	var run := SpeedLog.new("t", {})
	run.add(5000.0)
	run.add(9999.0)
	check(not run.line_due(0.5), "9999.5 ms of 10000")
	check(run.line_due(1.0), "10000 ms of 10000")
