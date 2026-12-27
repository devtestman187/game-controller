## The one town's gate: the party as the town's lots, and building that starts only for a change, waits while the town
## is put away and never leaves the caller waiting.
extends "res://tests/case.gd"

const Gate := preload("res://scripts/party/screens/town_gate.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const View := preload("res://scripts/house/house_town.gd")
const TownState := preload("res://tests/town_state.gd")
const TownBackdrop := preload("res://scripts/party/screens/town_backdrop.gd")

const SCREEN := Vector2i(1280, 720)


# Joined out of seat order: seat 3 first, then seat 2.
func _party() -> Party:
	var party := Party.new([Result.Game.RALLY] as Array[int], RandomNumberGenerator.new())
	party.join(3, 1)
	party.join(2, 2)
	party.player(1).name = "Ada"
	party.player(2).name = "Ben"
	return party


# Each lot's `field`, "free" for a free lot.
func _each(party: Party, field: String) -> Array:
	return Gate.lots_of(party).map(func(lot: ViewLot) -> Variant: return "free" if lot.free else lot.get(field))


func _rally(places: Array[int]) -> Result:
	var result := Result.new()
	result.kind = Result.Game.RALLY
	result.places = places
	return result


func _lots(points := 0) -> Array[ViewLot]:
	var party := _party()
	party.player(1).points = points
	return Gate.lots_of(party)


func _gate() -> Gate:
	var gate := Gate.new()
	await mount(gate, SCREEN)
	return gate


func _finish(gate: Gate) -> void:
	TownState.run(gate.view)


func test_lots_stand_in_seat_order_and_an_empty_seat_is_a_free_lot() -> void:
	var party := _party()
	eq(_each(party, "name"), ["free", "Ben", "Ada", "free"], "seats 2 and 3 of four")
	eq(Gate.lots_of(party).map(func(lot: ViewLot) -> int: return lot.seat), [1, 2, 3, 4], "each lot's seat")


func test_a_seat_past_the_fourth_adds_lots_up_to_it() -> void:
	var party := _party()
	party.join(6, 3)
	eq(Gate.lots_of(party).size(), 6, "up to seat 6")
	eq(Gate.lots_of(party)[4].free, true, "seat 5 is empty")


func test_a_lot_carries_the_players_look_points_and_rewards_in_the_order_won() -> void:
	var party := _party()
	var ada := party.player(1)
	ada.points = 7
	ada.look.color = 5
	ada.look.hat = "party"
	ada.rewards.append(Reward.new(Message.REWARD_CAR))
	ada.rewards.append(Reward.new(Message.REWARD_CUP))
	var lot := Gate.lots_of(party)[2]
	eq([lot.look.color, lot.look.hat, lot.points], [5, "party", 7], "look and points")
	eq(lot.rewards.map(func(reward: Reward) -> String: return reward.kind), ["car", "cup"], "oldest first")


func test_an_away_player_is_not_here() -> void:
	var party := _party()
	party.set_here(1, false)
	eq(_each(party, "here"), ["free", true, false, "free"], "Ada left")


func test_ready_shows_in_the_lobby_only() -> void:
	var party := _party()
	party.set_ready(1, true)
	eq(_each(party, "ready"), ["free", false, true, "free"], "in the lobby")
	party.phase = Party.Phase.BOARD
	eq(_each(party, "ready"), ["free", false, false, "free"], "on the board")


func test_every_lot_with_the_most_points_leads_and_none_at_zero() -> void:
	var party := _party()
	party.join(1, 3)
	eq(_each(party, "leads"), [false, false, false, "free"], "nobody has a point")
	party.player(1).points = 5
	party.player(2).points = 5
	party.player(3).points = 2
	eq(_each(party, "leads"), [false, true, true, "free"], "a tie at 5")


func test_champions_are_said_at_the_end_only() -> void:
	var party := _party()
	party.player(1).points = 5
	party.phase = Party.Phase.BOARD
	eq(_each(party, "champion"), ["free", false, false, "free"], "the party goes on")
	party.phase = Party.Phase.END
	eq(_each(party, "champion"), ["free", false, true, "free"], "Ada won")
	party.player(2).points = 5
	eq(_each(party, "champion"), ["free", true, true, "free"], "both")


func test_the_last_games_winner_cheers() -> void:
	var party := _party()
	eq(_each(party, "cheers"), ["free", false, false, "free"], "no game yet")
	party.last_result = _rally([2, 1])
	eq(_each(party, "cheers"), ["free", true, false, "free"], "Ben was first")


func test_a_town_is_built_a_piece_a_picture_and_done_says_so() -> void:
	var gate := await _gate()
	var said: Array = []
	gate.view.ahead.done.connect(func() -> void: said.append(gate.is_standing()))
	eq(gate.build(_lots(), 0.0, 0.0), true, "something to wait for")
	eq(gate.is_standing(), false, "not yet")
	check(gate.view.ahead.left() > 3, "in pieces")
	_finish(gate)
	eq(said, [true], "done, once, with the town standing")
	var built := range(4).map(func(i: int) -> bool: return gate.view.has_node("Built/Lot%d" % i))
	eq(built, [false, true, true, false], "a house for seats 2 and 3, free places stay empty")


func test_the_same_lots_again_do_not_start_over() -> void:
	var gate := await _gate()
	gate.build(_lots(), 0.0, 0.0)
	var all := gate.view.ahead.left()
	TownState.run(gate.view, 3)
	eq(gate.build(_lots(), 0.0, 0.0), true, "still to wait for")
	eq(gate.view.ahead.left(), all - 3, "three pieces done stay done")
	_finish(gate)
	eq(gate.build(_lots(), 0.0, 0.0), false, "nothing to wait for")
	eq(gate.view.ahead.left(), 0, "nothing queued")


func test_changed_lots_are_built_as_a_town_shown_at_once() -> void:
	var gate := await _gate()
	gate.build(_lots(), 0.0, 0.0)
	_finish(gate)
	eq(gate.build(_lots(4), 0.0, 0.0), true, "Ada has points now")
	_finish(gate)
	var view := View.new()
	await mount(view, SCREEN)
	view.show_town(_lots(4), 0.0, 0.0)
	eq(TownState.differences(TownState.of(gate.view), TownState.of(view)), [] as Array[String], "the same town")


func test_the_same_lots_on_a_screen_of_another_size_are_built_again() -> void:
	var gate := Gate.new()
	var screen := await mount(gate, SCREEN)
	gate.build(_lots(), 0.0, 0.0)
	_finish(gate)
	screen.size = Vector2i(956, 440)
	await settle()
	eq(gate.build(_lots(), 0.0, 0.0), true, "the camera and signs have to move to fit")
	check(gate.view.ahead.left() > 0, "queued")


func test_a_town_put_away_is_out_of_the_tree_and_waits() -> void:
	var gate := await _gate()
	gate.build(_lots(), 0.0, 0.0)
	TownState.run(gate.view, 3)
	var left := gate.view.ahead.left()
	gate.set_shown(false)
	await settle()
	eq(gate.view.is_inside_tree(), false, "nothing of it is drawn")
	eq(gate.view.ahead.left(), left, "nothing of it is built")
	gate.set_shown(true)
	eq(gate.view.ahead.left(), left, "it goes on where it was")
	eq(gate.view.camera.is_current(), true, "seen through its own camera")
	await settle()
	check(gate.view.ahead.left() < left, "building again")


func test_lots_given_while_put_away_are_built_when_put_back() -> void:
	var gate := await _gate()
	gate.build(_lots(), 0.0, 0.0)
	_finish(gate)
	gate.set_shown(false)
	eq(gate.build(_lots(4), 0.0, 0.0), true, "to be built")
	eq(gate.is_standing(), false, "the old town is not the one asked for")
	eq(gate.view.ahead.left(), 0, "nothing while away")
	gate.set_shown(true)
	check(gate.view.ahead.left() > 0, "queued on return")
	_finish(gate)
	eq(gate.is_standing(), true, "stands")


func test_a_town_asked_for_before_the_gate_is_in_the_tree_is_built_once_it_is() -> void:
	var gate := Gate.new()
	eq(gate.build(_lots(), 0.0, 0.0), true, "to be built")
	await mount(gate, SCREEN)
	await settle()
	_finish(gate)
	eq(gate.is_standing(), true, "stands")


func test_cancel_says_done_and_the_next_build_starts() -> void:
	var gate := await _gate()
	var said: Array = []
	gate.view.ahead.done.connect(func() -> void: said.append(true))
	gate.build(_lots(), 0.0, 0.0)
	gate.cancel()
	eq(said.size(), 1, "whoever waits is let go")
	eq(gate.is_standing(), false, "not built")
	gate.set_shown(false)
	gate.set_shown(true)
	eq(gate.view.ahead.left(), 0, "a cancelled town does not come back by itself")
	gate.build(_lots(), 0.0, 0.0)
	check(gate.view.ahead.left() > 0, "asked again, built again")


func test_a_list_thrown_out_by_another_is_built_again_when_asked() -> void:
	var gate := await _gate()
	gate.build(_lots(), 0.0, 0.0)
	gate.view.ahead.cancel()
	gate.build(_lots(), 0.0, 0.0)
	check(gate.view.ahead.left() > 0, "the town was not finished")


func test_a_gate_freed_while_the_town_is_away_frees_the_town() -> void:
	var gate := Gate.new()
	var view := gate.view
	gate.set_shown(false)
	gate.free()
	eq(is_instance_valid(view), false, "nothing left behind")


func _colored(color: int) -> Array[ViewLot]:
	var party := _party()
	party.player(1).look.color = color
	return Gate.lots_of(party)


## A phone sends another look at every picture, three times as long as one building takes.
func test_a_look_changed_at_every_picture_still_lets_the_town_stand_and_shows_the_last() -> void:
	var gate := await _gate()
	var backdrop := TownBackdrop.new()
	gate.get_parent().add_child(backdrop)
	backdrop.attach(gate)
	backdrop.show_over(true)
	backdrop.ask(_colored(3), 0.0, 0.0, Vector2.ZERO)
	var pictures := gate.view.ahead.left() * 3
	for i in pictures:
		backdrop.ask(_colored(3 if i % 2 == 0 else 5), 0.0, 0.0, Vector2.ZERO)
		await tree.process_frame
	eq(backdrop.revealed, true, "the town has stood under the page")
	backdrop.ask(_colored(6), 0.0, 0.0, Vector2.ZERO)
	for i in pictures:
		if gate.is_standing():
			break
		await tree.process_frame
	eq(gate.is_standing(), true, "the last look stands")
	var view := View.new()
	await mount(view, SCREEN)
	view.show_town(_colored(6), 0.0, 0.0)
	eq(TownState.differences(TownState.of(gate.view), TownState.of(view)), [] as Array[String], "in color 6")


## A lot with another animal or face is another town, though its color and hat are the same.
func test_another_animal_or_face_is_built_again() -> void:
	var gate := await _gate()
	gate.build(_lots(), 0.0, 0.0)
	_finish(gate)
	var party := _party()
	party.player(1).look.animal = "frog"
	eq(gate.build(Gate.lots_of(party), 0.0, 0.0), true, "a frog now")
	_finish(gate)
	party.player(1).look.face = "wink"
	eq(gate.build(Gate.lots_of(party), 0.0, 0.0), true, "it winks now")


## The look page changes animals and faces at every picture, as it does colors: the half-built town is finished first.
func test_another_animal_or_face_lets_a_half_built_town_finish() -> void:
	var gate := await _gate()
	gate.build(_lots(), 0.0, 0.0)
	TownState.run(gate.view, 3)
	var left := gate.view.ahead.left()
	var party := _party()
	party.player(1).look.animal = "frog"
	party.player(1).look.face = "wink"
	gate.build(Gate.lots_of(party), 0.0, 0.0)
	eq(gate.view.ahead.left(), left, "the queued list stays")


func test_an_animal_changed_while_the_town_is_built_is_built_once_after_it() -> void:
	var gate := await _gate()
	# Mounted first: mounting waits for pictures, in which the gate would go on building.
	var view := View.new()
	await mount(view, SCREEN)
	var stood: Array[bool] = []
	gate.stood.connect(func() -> void: stood.append(true))
	gate.build(_lots(), 0.0, 0.0)
	var pieces := gate.view.ahead.left()
	TownState.run(gate.view, 3)
	var party := _party()
	party.player(1).look.animal = "frog"
	gate.build(Gate.lots_of(party), 0.0, 0.0)
	# Room for three towns: the one that was begun, the frog's, and one too many, which must not come.
	TownState.run(gate.view, pieces * 3)
	eq(stood.size(), 2, "the town begun, then the frog's")
	eq(gate.view.ahead.left(), 0, "nothing more queued")
	view.show_town(Gate.lots_of(party), 0.0, 0.0)
	eq(TownState.differences(TownState.of(gate.view), TownState.of(view)), [] as Array[String], "with the frog")
	eq(gate.build(Gate.lots_of(party), 0.0, 0.0), false, "nothing to wait for")


func test_a_change_of_more_than_a_look_replaces_a_half_built_town() -> void:
	var gate := await _gate()
	gate.build(_lots(), 0.0, 0.0)
	TownState.run(gate.view, 3)
	gate.build(_lots(4), 0.0, 0.0)
	# Had the old list been finished first, a second one would follow it and the town would not stand yet.
	TownState.run(gate.view, gate.view.ahead.left())
	eq(gate.is_standing(), true, "the queued list was the new one")
