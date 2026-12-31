## The small map's order: a car's head follows its place, the dots that lead lie on top, the player's own above all, and
## the heads are drawn again only when something changed. The heads themselves are test_race_map_heads.gd's.
extends "res://tests/case.gd"

const FakeRace := preload("res://tests/fake_race.gd")
const Hud := preload("res://scripts/race/race_hud.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const NOTCH_PX := 47.0
const BAR_PX := 21.0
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


func _hud(race: FakeRace, screen: Vector2i) -> Hud:
	var hud := Hud.new()
	hud.add_child(Camera3D.new())
	await mount(hud, screen)
	hud.lay_out(_safe(screen))
	hud.map.player_id = race.players[0].id
	hud.refresh(race, Steer.Kind.NONE, 0.0)
	await settle()
	return hud


func test_the_drawing_order_follows_a_pass_for_the_lone_player_on_any_seat() -> void:
	for seat: int in [0, 3]:
		var race := _race(seat)
		var hud: Hud = await _hud(race, Vector2i(844, 390))
		var own := race.players[0].id
		eq(race.order.size(), 4, "cars in the race")
		eq(hud.map.draw_order().back(), own, "own on top, seat %d" % seat)
		race.order.reverse()
		hud.refresh(race, Steer.Kind.NONE, RANK_S)
		var want: Array[String] = []
		for i: int in [3, 2, 1, 0]:
			if race.order[i] != own:
				want.append(race.order[i])
		want.append(own)
		eq(hud.map.draw_order(), want, "after the pass, seat %d" % seat)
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
