## The end of a phone's moment: what waits for the own floor to land (words, cheer, "+N"), the end page's "New party",
## and the last game's two "+3" inside the safe area. Times are after the fall's own start: a single floor lands 0.7 of
## its 1 s turn later; of two floors, each with half a turn, the lower at 0.35 s and the upper at 0.85 s.
extends "res://tests/party_phone_case.gd"

const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")

const PICTURES := 400
## The three phones the "+" must be whole on.
const PHONES: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)],
]


func _lot() -> PhoneLot:
	return _phone().pages.lot


func _finish() -> void:
	var result := Result.new()
	result.places = [1, 2] as Array[int]
	result.kind = Result.Game.RALLY
	var kinds: Array[int] = [Result.Game.RALLY]
	hosting.party.kinds = kinds
	check(hosting.party.game_done(result), "the game is done")
	await _heard()
	hosting.ask(Asks.What.NEXT, hosting.party.turn)
	await _heard()


## This phone won and its fall's time is the test's, from just after the reward came.
func _to_reward(games := 5, screen: Array = SCREENS[0]) -> void:
	await _to_game(screen, games, true)
	hosting.party.reward_length_ms = 600000
	await _finish()
	_lot().set_process(false)
	for i in PICTURES:
		if _lot().is_standing():
			return
		await tree.process_frame
	check(false, "the lot stands")




# Steps the fall to `after_s` past its start. The fall is read here so that these rules hold for any group.
func _to(after_s: float) -> void:
	_lot().advance(_lot()._fall.start_s() + after_s - _lot()._fall.time_s)


func _toy() -> Node3D:
	return _lot().view.get_node("Built/Lot0/Toy") as Node3D


func _signed(name: String) -> bool:
	return (_lot().get_node(name) as Label).visible


func _arm_is(raised: float) -> bool:
	return (_toy().get_node("ArmRight") as Node3D).transform.is_equal_approx(Toy.arm_at(0, raised, true))


func test_words_cheer_and_plus_wait_for_the_floor_to_land() -> void:
	await _to_reward()
	var up_mesh: Mesh = null
	_to(0.5)
	eq(_words("RewardWords"), "", "no words before the floor has landed")
	check(not _signed("PlusSign"), "no +3 in the air")
	check(_arm_is(0.0), "arms down")
	# Negative about X tips the head back.
	check(_toy().rotation.x < -0.1, "looks up: %s" % _toy().rotation.x)
	up_mesh = (_toy().get_node("Body") as MeshInstance3D).mesh
	_to(1.1)
	eq(_words("RewardWords"), "You won a trophy!", "words once landed")
	check(_signed("PlusSign"), "+3 once landed")
	check(_arm_is(1.0), "arms up")
	eq(_toy().rotation.x, 0.0, "upright")
	check((_toy().get_node("Body") as MeshInstance3D).mesh != up_mesh, "the cheering face only now")


func test_with_two_floors_each_plus_comes_at_its_landing_and_the_words_at_the_last() -> void:
	await _to_reward(1)
	_to(0.25)
	check(not _signed("PlusSignUnder"), "none before the lower lands at 0.35 s")
	_to(0.6)
	check(_signed("PlusSignUnder") and not _signed("PlusSign"), "the lower's only at 0.6 s")
	eq(_words("RewardWords"), "", "no words between the two")
	_to(1.2)
	check(_signed("PlusSign"), "the upper's")
	eq(_words("RewardWords"), "You won a trophy!", "words")


func test_both_plus_of_the_last_game_are_whole_inside_the_safe_area() -> void:
	for screen: Array in PHONES:
		await _to_reward(1, screen)
		_lot().advance(8.0)
		var safe: Rect2 = screen[1]
		for name: String in ["PlusSign", "PlusSignUnder"]:
			var plus := _lot().get_node(name) as Label
			check(plus.visible, "%s shown on %s" % [name, screen[0]])
			check(safe.encloses(plus.get_global_rect()), "%s inside %s: %s" % [name, safe, plus.get_global_rect()])
		unmount()


func test_new_party_is_as_large_as_the_games_small_buttons_whole_and_off_the_card() -> void:
	for screen: Array in PHONES:
		await _to_game(screen, 1, true)
		await _finish()
		await _watch_moment()
		await _heard()
		var button := _seen("Fresh") as Button
		check(button != null, "New party on %s" % screen[0])
		if button == null:
			return
		var safe: Rect2 = screen[1]
		var size := button.get_theme_font_size("font_size")
		check(size >= int(safe.size.y * RaceHud.TEXT_HIGH), "text %s on %s" % [size, screen[0]])
		var least := button.get_combined_minimum_size()
		check(least.x <= button.size.x + 0.5 and least.y <= button.size.y + 0.5, "whole: %s in %s" % [least, button.size])
		check(safe.encloses(button.get_global_rect()), "inside: %s" % button.get_global_rect())
		# The card has no node name of its own.
		var card: Control = _phone().pages.ended._card
		check(not card.get_global_rect().intersects(button.get_global_rect()), "off the card on %s" % screen[0])
		unmount()
