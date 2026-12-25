## The town follows the color set in use: asked for again after a change of "Colorblind mode", what stands in a
## player's color is built anew, and whoever only asks when something differs sees the change too.
extends "res://tests/case.gd"

const Gate := preload("res://scripts/party/screens/town_gate.gd")
const ShownParty := preload("res://scripts/party/screens/shown_party.gd")
const RewardAhead := preload("res://scripts/party/screens/reward_ahead.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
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


func _lot(seat: int, color: int, kinds: Array) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = seat
	lot.name = "Ada" if seat == 1 else "Ben"
	lot.look = PlayerLook.new(color, PlayerLook.of_seat(color + 1).hat)
	lot.points = seat
	for kind: String in kinds:
		lot.rewards.append(Reward.new(kind, "windmill" if kind == Message.REWARD_STATUE else ""))
	return lot


# Ada has a statue, a small car and a cup (with its band, car and driver); Ben has nothing yet, only the empty stand.
func _lots(champion := false) -> Array[ViewLot]:
	var out: Array[ViewLot] = [_lot(1, GREEN, [Message.REWARD_STATUE, Message.REWARD_CAR, Message.REWARD_CUP]),
		_lot(2, RED, [])]
	out[0].champion = champion
	for seat: int in [3, 4]:
		var free := ViewLot.new()
		free.seat = seat
		free.free = true
		out.append(free)
	return out


# A town that stands in the colors everyone sees, then asked for again, the same lots, in the blue-yellow set.
func _switched(champion := false) -> Gate:
	var gate := Gate.new()
	await mount(gate, SCREEN)
	gate.build(_lots(champion), 0.0, 0.0)
	State.run(gate.view)
	PlayerColors.use(PlayerColors.BLUE_YELLOW)
	gate.build(_lots(champion), 0.0, 0.0)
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


func test_the_cup_band_the_small_car_and_the_statue_are_in_the_new_color() -> void:
	var gate := await _switched()
	var rewards := gate.view.get_node("Built/Lot0").find_children("Reward*", "Node3D", false, false)
	eq(rewards.size(), 3, "statue, small car and cup")
	for reward: Node in rewards:
		_check_painted(reward, GREEN_AFTER, GREEN_BEFORE, reward.name)


func test_the_circle_of_a_player_without_a_reward_is_in_the_new_color() -> void:
	var gate := await _switched()
	_check_painted(gate.view.get_node("Built/Lot1/Reward0"), RED_AFTER, RED_BEFORE, "the empty stand")


func test_the_name_cards_frames_are_in_the_new_colors() -> void:
	var gate := await _switched()
	for i in 2:
		var card := gate.view.signs.get_node("Card%d" % i) as Control
		var frame := (card.get_theme_stylebox("panel") as StyleBoxFlat).border_color
		eq(frame, Color([GREEN_AFTER, RED_AFTER][i]), "card %d" % i)


func test_the_ends_large_toy_and_its_cup_are_in_the_new_color() -> void:
	var gate := await _switched(true)
	var champion := gate.view.get_node("Built/Champ0")
	var parts := champion.find_children("*", "Node3D", false, false)
	var named := parts.filter(func(part: Node) -> bool: return part.name != "Shade")
	eq(named.size(), 2, "toy and cup")
	for part: Node in named:
		_check_painted(part, GREEN_AFTER, GREEN_BEFORE, part.name)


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


func test_a_moment_got_ready_before_the_change_is_made_anew_with_its_headline() -> void:
	var party := _party()
	party.player(1).look.color = GREEN
	party.player(1).rewards.append(Reward.new(Message.REWARD_CUP))
	party.player(1).points = 3
	party.rewarded = [1] as Array[int]
	party.gains = {1: 3}
	var gate := Gate.new()
	await mount(gate, SCREEN)
	var ahead := RewardAhead.new()
	var area := Rect2(Vector2.ZERO, SCREEN)
	ahead.follow(gate, party, area)
	State.run(gate.view)
	var old := gate.view.signs.get_node_or_null("Headline0")
	check(old != null, "a headline before")
	var old_id := 0 if old == null else old.get_instance_id()
	PlayerColors.use(PlayerColors.BLUE_YELLOW)
	ahead.follow(gate, party, area)
	State.run(gate.view)
	eq(ahead.asks, 2, "the town is asked again")
	var headline := gate.view.signs.get_node_or_null("Headline0")
	check(headline != null and headline.get_instance_id() != old_id, "a new headline")
	_check_painted(gate.view.get_node("Built/Lot0/Toy"), GREEN_AFTER, GREEN_BEFORE, "the winner's toy")
