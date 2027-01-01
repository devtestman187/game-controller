## The small map's box on the wide board (loop_b, 18 by 12 tiles): the board's shape, no wider than the car's band
## leaves, and clear of the HUD's other parts. loop_a's square box stays as tall as it always was.
extends "res://tests/case.gd"

const FakeRace := preload("res://tests/fake_race.gd")
const Hud := preload("res://scripts/race/race_hud.gd")
const HudMap := preload("res://scripts/race/race_hud_map.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## The screens of test_race_screen.gd, with a notch on each side and a home bar below.
const SCREENS: Array[Vector2i] = [Vector2i(844, 390), Vector2i(956, 440), Vector2i(1280, 800), Vector2i(1920, 1080)]
const NOTCH_PX := 47.0
const BAR_PX := 21.0
## The map is this share of the safe height, as it has always been; written out here so that a change shows.
const MAP_SHARE := 0.3
## loop_b's board is 18 tiles wide and 12 tall (rally_track_loop_b.gd), so its box is 1.5 times as wide as tall.
const LOOP_B_RATIO := 1.5
## loop_b's box width by hand, under 1.5 times MAP_SHARE of the height on every screen here. The safe areas are 750x369
## and 862x419 (16:9 or wider: half the width less 0.58 of the height, 375 - 214.02 and 431 - 243.02), then 1186x779 and
## 1826x1059 (narrower than 16:9: 0.2 of the width).
const LOOP_B_WIDE_PX: Array[float] = [160.98, 187.98, 237.2, 365.2]
## The own head is 1.35 times the others', which are 0.055 of the safe height and at least 4% of the screen's: at
## 1280x800 that is ceil(max(32, 0.055 * 779 = 42.8)) = 43, the own one round(58.05) = 58, its half 29. The road is 2
## tiles of the longer side, as before.
const PLAYER_DOT_PX := 29.0
## The room past the map's box a head may take, as a share of the safe height: the margin round it.
const PAST_SHARE := 0.02
const ROAD_TILES := 2.0
const LOOP_B_LONGER_TILES := 18.0
## Pixel slack for float sums; a point on the board's edge sits exactly on the box's edge.
const SLACK_PX := 0.001


static func _safe(screen: Vector2i) -> Rect2:
	return Rect2(NOTCH_PX, 0, screen.x - 2.0 * NOTCH_PX, screen.y - BAR_PX)


static func _high_px(screen: Vector2i) -> float:
	return _safe(screen).size.y * MAP_SHARE


func _race(track_id: String) -> FakeRace:
	var options := Options.new()
	options.track_id = track_id
	options.laps = 10
	return FakeRace.new(options, 1)


## The HUD over a race on the track, every text at its longest, laid out as the page lays it out.
func _full_hud(track_id: String, screen: Vector2i) -> Hud:
	var race := _race(track_id)
	race.lap_shown = 10
	race.bolts_shown = 99
	race.countdown_s = 3.0
	race.last_call_s = 10.0
	var hud := Hud.new()
	# The HUD lies over the 3D world, so it needs a camera, as in test_race_screen.gd.
	hud.add_child(Camera3D.new())
	await mount(hud, screen)
	hud.lay_out(_safe(screen))
	hud.refresh(race, Steer.Kind.LEFT, 0.0)
	await settle()
	return hud


func _near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < SLACK_PX, "%s: got %s, want %s" % [what, got, want])


func _inside(map: HudMap, at: Vector2, what: String) -> void:
	var inside := at.x >= -SLACK_PX and at.x <= map.size.x + SLACK_PX
	inside = inside and at.y >= -SLACK_PX and at.y <= map.size.y + SLACK_PX
	check(inside, "%s at %s outside the box %s" % [what, at, map.size])


## A party's cars are named after their seats, up to seat 8, and seat n takes color n - 1.
func test_a_dot_takes_its_cars_color_whatever_the_car_is_called() -> void:
	var players: Array[RacePlayer] = [RacePlayer.new("s5", 4), RacePlayer.new("s8", 7)]
	var map := HudMap.new()
	map.player_id = "s5"
	map.show_cars(RaceSession.new(Options.new(), 1, players))
	eq([map.dot_color("s5"), map.dot_color("s8")], [PlayerColors.of(4), PlayerColors.of(7)], "seats 5 and 8")
	map.free()


## A car that is not in the next race has no head there: drawn from the last race's place, its picture would be missing.
func test_the_next_race_keeps_no_car_of_the_last_one() -> void:
	var map := HudMap.new()
	map.size = Vector2(200, 200)
	map.player_id = "s5"
	map.show_cars(RaceSession.new(Options.new(), 1, [RacePlayer.new("s5", 4), RacePlayer.new("s8", 7)] as Array[RacePlayer]))
	# A car with no place on the map reads as the board's corner.
	var nowhere := map.on_map(Vector2.ZERO)
	check(map.dot_at("s8") != nowhere, "s8 is on the map in its own race")
	map.show_cars(RaceSession.new(Options.new(), 1, [RacePlayer.new("s5", 4)] as Array[RacePlayer]))
	eq(map.dot_at("s8"), nowhere, "s8 in a race without it")
	check(map.dot_at("s5") != nowhere, "s5 is on the map")
	map.free()


func test_loop_b_box_keeps_its_boards_shape_in_the_width_left() -> void:
	for i in SCREENS.size():
		var hud: Hud = await _full_hud("loop_b", SCREENS[i])
		_near(hud.map.size.x, LOOP_B_WIDE_PX[i], "width at %s" % SCREENS[i])
		_near(hud.map.size.y, LOOP_B_WIDE_PX[i] / LOOP_B_RATIO, "height at %s" % SCREENS[i])
		unmount()


func test_loop_a_box_stays_square_at_todays_size() -> void:
	for screen in SCREENS:
		var hud: Hud = await _full_hud("loop_a", screen)
		_near(hud.map.size.x, _high_px(screen), "width at %s" % screen)
		_near(hud.map.size.y, _high_px(screen), "height at %s" % screen)
		unmount()


func test_every_loop_point_lies_inside_the_loop_b_box() -> void:
	var hud: Hud = await _full_hud("loop_b", SCREENS[2])
	var map := HudMap.new()
	map.size = hud.map.size
	var race := _race("loop_b")
	var track: RallyTrack = race.sim.track
	for i in HudMap.LOOP_POINTS + 1:
		var at := track.point_at(track.length() * i / HudMap.LOOP_POINTS)
		race.sim.cars["you"].x = at.x
		race.sim.cars["you"].y = at.y
		map.show_cars(race)
		_inside(map, map.dot_at("you"), "loop point %d" % i)
	map.free()
	unmount()


## The map has no card; the player's head, the largest, stays within the box and the margin round it wherever a car can
## be round the loop: on the middle line, and as far to either side as a car's middle gets, the road's half width and the
## deepest grass (rally_rules.gd). Sampled four times as finely as the loop is drawn.
func test_every_head_lies_whole_in_the_box_and_its_margin_round_both_loops() -> void:
	for track_id: String in ["loop_a", "loop_b"]:
		for screen in SCREENS:
			var hud: Hud = await _full_hud(track_id, screen)
			var past := floorf(_safe(screen).size.y * PAST_SHARE)
			var card := Rect2(Vector2.ZERO, hud.map.size).grow(past + SLACK_PX)
			var race := _race(track_id)
			var track: RallyTrack = race.sim.track
			var reach := track.road_width / 2.0 + Rules.EDGE_GRASS_DEPTH_TILES
			var outside := 0
			for i in HudMap.LOOP_POINTS * 4:
				var along := track.length() * i / (HudMap.LOOP_POINTS * 4)
				var at := track.point_at(along)
				var way := track.tangent_at(along)
				for side: float in [-reach, 0.0, reach]:
					race.sim.cars["you"].x = at.x - way.y * side
					race.sim.cars["you"].y = at.y + way.x * side
					hud.map.show_cars(race)
					var dot := Rect2(hud.map.dot_at("you"), Vector2.ZERO).grow(hud.map.dot_radius("you"))
					outside += 0 if card.encloses(dot) else 1
			eq(outside, 0, "places where the head leaves the box and its margin, %s at %s" % [track_id, screen])
			unmount()


func test_the_heads_are_sized_for_their_screen_and_the_road_for_the_map() -> void:
	var hud: Hud = await _full_hud("loop_b", SCREENS[2])
	var high := LOOP_B_WIDE_PX[2] / LOOP_B_RATIO
	_near(hud.map.dot_radius("you"), PLAYER_DOT_PX, "player dot")
	_near(hud.map.road_px(), high * ROAD_TILES / LOOP_B_LONGER_TILES * 0.5, "road")
	unmount()


func test_the_loop_b_box_covers_no_button_or_text_of_the_hud() -> void:
	for screen in SCREENS:
		var hud: Hud = await _full_hud("loop_b", screen)
		var map := hud.map.get_global_rect()
		check(_safe(screen).grow(SLACK_PX).encloses(map), "map %s outside the safe area at %s" % [map, screen])
		var others: Array[Rect2] = [hud.place_chip.get_global_rect(), hud.lap_chip.get_global_rect(),
			hud.bolts_chip.get_global_rect(), hud.count_chip.get_global_rect(), hud.call_chip.get_global_rect(),
			hud.arrows.arrow_rect(Steer.Kind.LEFT), hud.arrows.arrow_rect(Steer.Kind.RIGHT), hud.back_rect()]
		for i in others.size():
			check(others[i].has_area(), "part %d is empty at %s" % [i, screen])
			check(not map.intersects(others[i]), "map %s covers part %d %s at %s" % [map, i, others[i], screen])
		unmount()
