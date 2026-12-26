## When what happens on the title's street (scripts/title/title_acts.gd): the show of the build plan's table, then a
## calm street with one small thing every 12 s; who wins which prize, turn by turn, and whose colors the towers have.
extends "res://tests/case.gd"

const Acts := preload("res://scripts/title/title_acts.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")

## The show's length (plan: 8.5 s) and the calm street's beat.
const SHOW := 8.5
const EVERY := 12.0


func test_nothing_moves_while_the_name_flies_in() -> void:
	for t: float in [0.0, 1.0, 1.9]:
		var a := Acts.at(t)
		check(a.cars_s < 0.0 and a.wave == 0.0 and a.fly < 0.0 and not a.landed and a.cheer_s < 0.0,
			"something happens at %.1f s" % t)
		check(not a.calm, "calm at %.1f s" % t)


func test_the_cars_race_and_the_first_toy_waves_once_the_name_is_whole() -> void:
	var a := Acts.at(3.5)
	# The pack sets off at 2.0 s, so at 3.5 s it is 1.5 s on its way.
	check(absf(a.cars_s - 1.5) < 0.001, "cars %.2f s on their way, want 1.5" % a.cars_s)
	check(a.wave > 0.9, "wave %.2f at 3.5 s" % a.wave)


func test_the_prize_flies_in_after_the_cars_and_lands_as_the_new_floor() -> void:
	var flying := Acts.at(6.0)
	check(flying.fly > 0.1 and flying.fly < 0.9 and not flying.landed, "not on its way at 6 s: %.2f" % flying.fly)
	var down := Acts.at(7.0)
	check(down.landed and down.fly < 0.0, "not landed at 7 s")
	check(down.rise > 0.99, "the roof is %.2f of the way up" % down.rise)


func test_the_winner_cheers_with_confetti_until_the_show_is_over() -> void:
	var a := Acts.at(7.5)
	check(a.cheer > 0.9 and a.cheer_s > 0.0 and a.cheer_s < 2.0, "cheer %.2f, %.2f s" % [a.cheer, a.cheer_s])
	var after := Acts.at(SHOW)
	eq(after.cheer_s, -1.0, "confetti after the show")
	eq(after.cheer, 0.0, "arms after the show")
	eq(after.landed, true, "the floor stays")
	eq(after.calm, true, "calm after the show")


func test_every_12_s_one_small_thing_cars_and_a_wave_in_turn() -> void:
	eq(Acts.at(SHOW + 6.0).calm, true, "calm between")
	var cars := Acts.at(SHOW + EVERY + 0.5)
	check(cars.cars_s > 0.4 and cars.wave == 0.0, "no cars alone after 12 s: %.2f %.2f" % [cars.cars_s, cars.wave])
	eq(cars.calm, false, "calm with cars")
	var waving := Acts.at(SHOW + 2.0 * EVERY + 1.0)
	check(waving.wave > 0.9 and waving.cars_s < 0.0, "no wave alone after 24 s: %.2f %.2f" % [waving.cars_s, waving.wave])
	eq(waving.calm, false, "calm with a wave")


func test_nothing_strong_happens_twice_at_once_and_calm_stays_floored() -> void:
	var worst := ""
	var t := 0.0
	while t < 120.0:
		var a := Acts.at(t)
		var strong := int(a.cars_s >= 0.0) + int(a.fly >= 0.0) + int(a.cheer_s >= 0.0)
		if strong > 1 or (t >= SHOW and (a.fly >= 0.0 or a.cheer_s >= 0.0 or not a.landed)):
			worst = "at %.2f s" % t
		t += 0.05
	eq(worst, "", "two strong things, or a show after the show")


func test_the_first_turn_is_purple_and_the_dragon_and_the_next_is_another_of_both() -> void:
	eq(Acts.winner(0), 2, "winner of turn 0 (purple)")
	eq(Acts.prize(0), "dragon", "prize of turn 0")
	check(Acts.winner(1) != 2 and Acts.prize(1) != "dragon", "turn 1 as turn 0")
	for turn in 40:
		check(Acts.waver(turn) != Acts.winner(turn), "turn %d: one toy waves and cheers" % turn)


func test_the_winner_has_one_floor_more_and_no_other_tower_has_its_prize() -> void:
	for turn in 12:
		var own := Acts.floors(turn)
		eq(own.size(), 4, "towers")
		var best: Array[HouseFloor] = own[Acts.winner(turn)]
		eq(best.size(), 3, "turn %d: the winner's floors with the new one" % turn)
		eq(best[-1].puzzle, Acts.prize(turn), "turn %d: the new floor's prize" % turn)
		var same := 0
		var all := 0
		for tower in own:
			for each: HouseFloor in tower:
				same += int(each.puzzle == Acts.prize(turn))
				all += 1
		eq(same, 1, "turn %d: towers with the new prize" % turn)
		eq(all, 10, "turn %d: floors in all" % turn)


func test_with_no_own_toy_the_towers_are_the_first_four_colors() -> void:
	eq(_colors(Acts.looks(0, null)), [0, 1, 2, 3], "colors")


func test_the_waving_toy_is_the_own_one_and_the_tower_of_that_color_takes_the_free_one() -> void:
	var own := PlayerLook.new(1, "cap")
	var looks := Acts.looks(0, own)
	# Turn 0: the first tower waves, so it is orange, and the orange one takes the first tower's blue.
	eq(_colors(looks), [1, 0, 2, 3], "colors")
	eq(looks[0].hat if not looks.is_empty() else "", "cap", "the own hat")


func test_an_own_color_no_tower_has_changes_the_waving_tower_alone() -> void:
	eq(_colors(Acts.looks(0, PlayerLook.new(4, "cap"))), [4, 1, 2, 3], "colors")


func _colors(looks: Array[PlayerLook]) -> Array:
	var out := []
	for each in looks:
		out.append(each.color)
	return out
