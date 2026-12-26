## The town follows the color set in use: asked for again after a change of "Colorblind mode", what stands in a
## player's color is built anew, and whoever only asks when something differs sees the change too.
extends "res://tests/case.gd"

const Gate := preload("res://scripts/party/screens/town_gate.gd")
const ShownParty := preload("res://scripts/party/screens/shown_party.gd")
const RewardAhead := preload("res://scripts/party/screens/reward_ahead.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const State := preload("res://tests/town_state.gd")

const SCREEN := Vector2i(1280, 720)
## Color 7 and color 6, first as everyone sees them and then in the blue-yellow set, from the approved list.
const GREEN := 7
const GREEN_BEFORE := "#2a8448"
const GREEN_AFTER := "#52f278"
const RED := 6
const RED_BEFORE := "#f20000"
const RED_AFTER := "#a92d2f"


func _lot(seat: int, color: int, puzzles: Array[String]) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = seat
	lot.name = "Ada" if seat == 1 else "Ben"
	lot.look = PlayerLook.new(color, PlayerLook.of_seat(color + 1).hat)
	lot.points = seat
	# Three stars: a statue for a puzzle, a gold cup and the car for a Rally ("").
	for puzzle in puzzles:
		lot.entries.append(Entry.of(puzzle, 3))
	return lot


# Ada's house has a statue floor, a cup floor and a floor with the car alone; Ben has nothing yet, only the bare house.
func _lots() -> Array[ViewLot]:
	var out: Array[ViewLot] = [_lot(1, GREEN, ["windmill", ""]), _lot(2, RED, [])]
	out[0].entries.append(Entry.of("", 1))
	for seat: int in [3, 4]:
		var free := ViewLot.new()
		free.seat = seat
		free.free = true
		out.append(free)
	return out


# A town that stands in the colors everyone sees, then asked for again, the same lots, in the blue-yellow set.
func _switched() -> Gate:
	var gate := Gate.new()
	await mount(gate, SCREEN)
	gate.build(_lots(), 0.0, 0.0)
	State.run(gate.view)
	PlayerColors.use(PlayerColors.BLUE_YELLOW)
	gate.build(_lots(), 0.0, 0.0)
	State.run(gate.view)
	return gate


func _check_painted(node: Node, after: String, before: String, what: String) -> void:
	check(State.painted(node, Color(after)), what + " in the new color")
	check(not State.painted(node, Color(before)), what + " not in the old color")


func test_the_same_lots_in_another_color_set_are_a_change() -> void:
	var gate := Gate.new()
	await mount(gate, SCREEN)
	gate.build(_lots(), 0.0, 0.0)
	State.run(gate.view)
	PlayerColors.use(PlayerColors.BLUE_YELLOW)
	eq(gate.would_change(_lots(), 0.0, 0.0, Vector2.ZERO), true, "would change")
	eq(gate.is_standing(), true, "what was asked last still stands")
	eq(gate.build(_lots(), 0.0, 0.0), true, "something to wait for")


func test_the_toys_stand_in_the_new_colors() -> void:
	var gate := await _switched()
	_check_painted(gate.view.get_node("Built/Lot0/Toy"), GREEN_AFTER, GREEN_BEFORE, "Ada's toy")
	_check_painted(gate.view.get_node("Built/Lot1/Toy"), RED_AFTER, RED_BEFORE, "Ben's toy")


# The frames are in the ink too, so it is "nothing in the old color" that holds for the prizes.
func test_the_floors_with_the_statue_the_cup_and_the_car_are_in_the_new_color() -> void:
	var gate := await _switched()
	eq(Entry.floors(_lots()[0].entries).size(), 3, "statue, cup and car floors")
	_check_painted(gate.view.house_of(0), GREEN_AFTER, GREEN_BEFORE, "Ada's house")


func test_the_house_of_a_player_without_a_floor_is_in_the_new_color() -> void:
	var gate := await _switched()
	_check_painted(gate.view.house_of(1), RED_AFTER, RED_BEFORE, "Ben's bare house")


func test_the_writings_plates_are_in_the_new_colors() -> void:
	var gate := await _switched()
	for i in 2:
		var plate := gate.view.writing_of(i).get_node("Plate") as Panel
		var fill := (plate.get_theme_stylebox("panel") as StyleBoxFlat).bg_color
		# The plate is the player's color darkened by 0.6, so that white reads on it.
		eq(fill, Color([GREEN_AFTER, RED_AFTER][i]).darkened(0.6), "plate %d" % i)


func _party() -> Party:
	var party := Party.new([Result.Game.RALLY] as Array[int], RandomNumberGenerator.new())
	party.join(1, 1)
	party.join(2, 2)
	party.player(1).name = "Ada"
	party.player(2).name = "Ben"
	return party


func test_a_page_that_only_asks_for_news_sees_another_color_set_as_news() -> void:
	var party := _party()
	var shown := ShownParty.new()
	eq(shown.changed(party), true, "the first look")
	eq(shown.changed(party), false, "nothing new")
	PlayerColors.use(PlayerColors.RED_GREEN)
	eq(shown.changed(party), true, "another set")
	eq(shown.changed(party), false, "and then nothing new")


func test_a_page_got_ready_before_the_change_is_made_anew() -> void:
	var party := _party()
	party.player(1).look.color = GREEN
	party.player(1).rewards.append(Reward.new(Message.REWARD_CUP))
	party.player(1).entries.append(Entry.of("", 3))
	party.player(1).points = 3
	party.rewarded = [1] as Array[int]
	party.gains = {1: 3}
	var gate := Gate.new()
	await mount(gate, SCREEN)
	var ahead := RewardAhead.new()
	var area := Rect2(Vector2.ZERO, SCREEN)
	ahead.follow(gate, party, area)
	State.run(gate.view)
	PlayerColors.use(PlayerColors.BLUE_YELLOW)
	ahead.follow(gate, party, area)
	State.run(gate.view)
	eq(ahead.asks, 2, "the town is asked again")
	_check_painted(gate.view.get_node("Built/Lot0/Toy"), GREEN_AFTER, GREEN_BEFORE, "the winner's toy")
	_check_painted(gate.view.house_of(0), GREEN_AFTER, GREEN_BEFORE, "the winner's house")
