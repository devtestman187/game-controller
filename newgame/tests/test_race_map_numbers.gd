## The small map tells the cars apart without color: each dot carries its car's place number, the same as the place
## chip's and the ranking's, large enough for a 6-year-old, and the dots that lead lie on top, the player's own above all.
extends "res://tests/case.gd"

const FakeRace := preload("res://tests/fake_race.gd")
const Hud := preload("res://scripts/race/race_hud.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Style := preload("res://scripts/style.gd")

## Screen and the least size in px a race text may have there: 14 on a phone, 2.5% of the height on a tablet and TV.
const FLOORS: Dictionary[Vector2i, float] = {Vector2i(844, 390): 14.0, Vector2i(1280, 800): 20.0,
	Vector2i(1920, 1080): 27.0}
const NOTCH_PX := 47.0
const BAR_PX := 21.0
## How tall a digit's ink is, as a share of the font size (Nunito's figures).
const DIGIT_TALL := 0.72
## The least width in px of the colored ring for the color to be seen at a glance, on the smallest screen.
const RING_LEAST_PX := 3.0
## Long enough that the standings are asked again (they are asked every 0.1 s).
const RANK_S := 0.2


static func _safe(screen: Vector2i) -> Rect2:
	return Rect2(NOTCH_PX, 0, screen.x - 2.0 * NOTCH_PX, screen.y - BAR_PX)


## The two races this map is shown in: the race for one, and the lone player of a party, here on seat 3, among the
## computer's cars. A race has at most four cars (limits.gd), so there is no map of eight.
func _race(seat: int = 0) -> FakeRace:
	var options := Options.new()
	options.track_id = "loop_b"
	var lone: Array[RacePlayer] = []
	if seat > 0:
		lone.append(RacePlayer.new("s%d" % seat, seat))
	var race := FakeRace.new(options, 1, lone)
	race.order = []
	race.order.assign(race.sim.cars.keys())
	return race


func _own(race: FakeRace) -> String:
	return race.players[0].id


func _hud(race: FakeRace, screen: Vector2i) -> Hud:
	var hud := Hud.new()
	hud.add_child(Camera3D.new())
	await mount(hud, screen)
	hud.lay_out(_safe(screen))
	hud.map.player_id = _own(race)
	hud.refresh(race, Steer.Kind.NONE, 0.0)
	await settle()
	return hud


func test_each_dot_has_the_cars_place_and_follows_a_pass() -> void:
	for seat: int in [0, 3]:
		var race := _race(seat)
		var hud: Hud = await _hud(race, Vector2i(844, 390))
		eq(race.order.size(), 4, "cars in the race")
		for i in 4:
			eq(hud.map.number_of(race.order[i]), i + 1, "number of %s, seat %d" % [race.order[i], seat])
		race.order.reverse()
		hud.refresh(race, Steer.Kind.NONE, RANK_S)
		for i in 4:
			eq(hud.map.number_of(race.order[i]), i + 1, "number of %s after the pass" % race.order[i])
		unmount()


func test_the_digit_meets_the_text_floor_on_phone_tablet_and_tv() -> void:
	for screen: Vector2i in FLOORS:
		for seat: int in [0, 3]:
			var hud: Hud = await _hud(_race(seat), screen)
			check(hud.map.digit_px >= FLOORS[screen],
				"digit %s px under %s at %s" % [hud.map.digit_px, FLOORS[screen], screen])
			unmount()


func test_the_digit_fits_in_the_light_middle_with_a_ring_round_it() -> void:
	for screen: Vector2i in FLOORS:
		var race := _race()
		var hud: Hud = await _hud(race, screen)
		var px := hud.map.digit_px
		var wide := Style.number_font().get_string_size("8", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(px, 1)).x
		# The digit's box has its corners inside the circle when the diagonal is no longer than the diameter.
		var diagonal := Vector2(wide, px * DIGIT_TALL).length()
		for id in race.order:
			var middle := hud.map.light_radius(id)
			check(diagonal <= middle * 2.0, "digit %s px in a middle of %s at %s" % [diagonal, middle, screen])
			var ring := hud.map.dot_radius(id) - middle
			check(ring >= RING_LEAST_PX, "ring of %s only %s px at %s" % [id, ring, screen])
		check(hud.map.dot_radius(_own(race)) > hud.map.dot_radius("cpu1"), "own dot larger at %s" % screen)
		unmount()


func test_better_places_lie_on_top_and_the_own_dot_above_all() -> void:
	var race := _race()
	race.order = ["cpu1", "cpu2", "you", "cpu3"]
	var hud: Hud = await _hud(race, Vector2i(844, 390))
	# Drawn first is underneath: fourth, then second, then first, and the player (third) last.
	eq(hud.map.draw_order(), ["cpu3", "cpu2", "cpu1", "you"] as Array[String], "drawn from the bottom up")
	race.order = ["cpu3", "you", "cpu2", "cpu1"]
	hud.refresh(race, Steer.Kind.NONE, RANK_S)
	eq(hud.map.draw_order(), ["cpu1", "cpu2", "cpu3", "you"] as Array[String], "after passes")
	unmount()


func test_the_dots_are_drawn_again_when_places_change_and_only_then() -> void:
	var race := _race()
	var hud: Hud = await _hud(race, Vector2i(844, 390))
	var drawn: Array[int] = [0]
	var dots := hud.map.get_child(0) as Control
	dots.draw.connect(func() -> void: drawn[0] += 1)
	hud.refresh(race, Steer.Kind.NONE, RANK_S)
	await settle()
	eq(drawn[0], 0, "nothing moved and nobody passed")
	race.order = ["you", "cpu1", "cpu2", "cpu3"]
	hud.refresh(race, Steer.Kind.NONE, RANK_S)
	await settle()
	eq(drawn[0], 1, "a pass with no car moved")
	unmount()
