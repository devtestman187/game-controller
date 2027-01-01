## The town built ahead: one small piece a picture, only what changed, nothing written while it stands.
extends "res://tests/case.gd"

const View := preload("res://scripts/town/town_view.gd")
const Ahead := preload("res://scripts/town/town_ahead.gd")
const Step := preload("res://scripts/town/town_step.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Layout := preload("res://scripts/town/town_layout.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")
const KeptState := preload("res://tests/kept_state.gd")

const SCREEN := Vector2i(1280, 720)
## The job's limit for one piece on this PC; the TV runs scripts about 13 times slower.
const MOST_PIECE_MS := 8.0
const PICTURES_MOST := 600


func _lots(count: int, hat_shift := 0) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in count:
		var lot := ViewLot.new()
		lot.seat = i + 1
		lot.name = ["Ada", "Ben", "Cy", "Dot"][i]
		lot.look = PlayerLook.of_seat(i + 1)
		if hat_shift > 0:
			lot.look.hat = PlayerLook.of_seat((i + hat_shift) % 8 + 1).hat
		for kind: String in [Message.REWARD_STATUE, Message.REWARD_CUP, Message.REWARD_CAR, Message.REWARD_CUP]:
			lot.rewards.append(Reward.new(kind, "windmill" if kind == Message.REWARD_STATUE else ""))
		out.append(lot)
	return out


func _view() -> View:
	var view := View.new()
	await mount(view, SCREEN)
	return view


func _finish(view: View) -> void:
	for i in PICTURES_MOST:
		if view.ahead.left() == 0:
			return
		await tree.process_frame
	check(false, "the town never finished")


func _lot_id(view: View, index: int, child := "") -> int:
	var node := view.find_child("Lot%d" % index, true, false)
	if node != null and child != "":
		node = node.get_node_or_null(child)
	check(node != null, "lot %d %s stands" % [index, child])
	return node.get_instance_id() if node != null else 0


func _box(view: View, card: String) -> int:
	var node := view.signs.get_node_or_null(card) as Control
	check(node != null, "there is " + card)
	return node.get_theme_stylebox("panel").get_instance_id() if node != null else 0


func test_one_piece_a_picture_and_done_said_once() -> void:
	var ahead := Ahead.new()
	await mount(ahead, SCREEN)
	var ran: Array[int] = []
	var said: Array[int] = []
	ahead.done.connect(func() -> void: said.append(ran.size()))
	var steps: Array[Step] = []
	for i in 3:
		steps.append(Step.new("x", func() -> void: ran.append(i)))
	ahead.build(steps)
	eq(ran.size(), 0, "nothing at once")
	await tree.process_frame
	await tree.process_frame
	check(ran.size() >= 1 and ran.size() <= 2, "one a picture: %d" % ran.size())
	await settle()
	await settle()
	eq(ran, [0, 1, 2], "all, in order")
	eq(said, [3], "said once, after the last")


func test_a_piece_that_waits_for_another_thread_is_not_run_before_it_can_be() -> void:
	var ahead := Ahead.new()
	await mount(ahead, SCREEN)
	var ran: Array[int] = []
	var there: Array[bool] = [false]
	var waiting := Step.new("code", func() -> void: ran.append(1))
	waiting.waits_for = func() -> bool: return there[0]
	ahead.build([waiting])
	await settle()
	eq([ran.size(), ahead.left()], [0, 1], "ran and left while it waits")
	there[0] = true
	await settle()
	eq([ran.size(), ahead.left()], [1, 0], "ran and left after")


func test_no_piece_is_over_the_limit() -> void:
	var kinds: Array[String] = []
	var best := await smallest(_town_ms.bind(KeptState.new(), kinds), MOST_PIECE_MS)
	check(best.size() > 10, "%d pieces" % best.size())
	for i in best.size():
		check(best[i] <= MOST_PIECE_MS, "piece %d %s: %.1f ms of %.0f" % [i, kinds[i], best[i], MOST_PIECE_MS])


# One go: each piece's time in ms of a town built from the stores as they were, so that every go is a first build. The
# hats are not the seats' own, which a test before this one may have built.
func _town_ms(stores: KeptState, kinds: Array[String]) -> Array[float]:
	stores.restore()
	kinds.clear()
	var view := await _view()
	var took: Array[float] = []
	for step in view.steps(_lots(4, 1), 0.0, 0.0):
		var start := Time.get_ticks_usec()
		step.run.call()
		took.append((Time.get_ticks_usec() - start) / 1000.0)
		kinds.append(step.kind)
	unmount()
	return took


func test_a_list_replaced_half_way_ends_as_the_new_one() -> void:
	var view := await _view()
	view.prepare(_lots(4), 0.0, 0.0)
	# Far enough in that a lot is half built.
	for i in 30:
		await tree.process_frame
	view.prepare(_lots(2), 0.0, 0.0)
	await _finish(view)
	for i in 2:
		var holder := view.find_child("Lot%d" % i, true, false)
		eq(holder.get_child_count() if holder != null else 0, 5, "lot %d has four rewards and a toy" % i)
	check(view.find_child("Lot2", true, false) == null, "no third lot")
	check(view.find_child("Next*", true, false) == null, "nothing left over")
	check(view.signs.has_node("Card1") and (view.signs.get_node("Card1") as Control).visible, "its card")


func test_a_change_cancelled_half_way_leaves_the_old_lot_standing() -> void:
	var view := await _view()
	view.show_town(_lots(2), 0.0, 0.0)
	var toy := _lot_id(view, 1, "Toy")
	var lots := _lots(2)
	lots[1].cheers = true
	view.prepare(lots, 0.0, 0.0)
	await tree.process_frame
	await tree.process_frame
	view.ahead.cancel()
	eq(_lot_id(view, 1, "Toy"), toy, "the old toy stands")
	view.show_town(lots, 0.0, 0.0)
	check(_lot_id(view, 1, "Toy") != toy, "then the new one")
	check(view.find_child("Next*", true, false) == null, "nothing left over")


func test_a_changed_lot_builds_only_its_own_parts() -> void:
	var view := await _view()
	view.show_town(_lots(3), 0.0, 0.0)
	var others: Array[int] = [_lot_id(view, 0), _lot_id(view, 0, "Toy"), _lot_id(view, 2, "Reward0")]
	var lots := _lots(3)
	lots[1].rewards.append(Reward.new(Message.REWARD_CAR))
	view.prepare(lots, 0.0, 0.0)
	await _finish(view)
	eq([_lot_id(view, 0), _lot_id(view, 0, "Toy"), _lot_id(view, 2, "Reward0")], others, "the others' nodes")


func test_name_points_and_ready_rewrite_only_that_sign() -> void:
	for what: String in ["name", "points", "ready"]:
		var view := await _view()
		view.show_town(_lots(3), 0.0, 0.0)
		var toy := _lot_id(view, 1, "Toy")
		var boxes: Array[int] = [_box(view, "Card0"), _box(view, "Card2")]
		var mine := _box(view, "Card1")
		var lots := _lots(3)
		lots[1].name = "Bo" if what == "name" else "Ben"
		lots[1].points = 7 if what == "points" else 0
		lots[1].ready = what == "ready"
		view.show_town(lots, 0.0, 0.0)
		eq([_box(view, "Card0"), _box(view, "Card2")], boxes, what + ": the other cards are not written")
		check(_box(view, "Card1") != mine, what + ": that card is")
		eq(_lot_id(view, 1, "Toy"), toy, what + ": the toy stays")
		unmount()


func test_another_number_of_lots_moves_what_stands() -> void:
	var view := await _view()
	view.show_town(_lots(2), 0.0, 0.0)
	var toy := _lot_id(view, 0, "Toy")
	view.prepare(_lots(3), 0.0, 0.0)
	await _finish(view)
	eq(_lot_id(view, 0, "Toy"), toy, "the same toy")
	eq((instance_from_id(toy) as Node3D).position, Layout.new(3).lots[0].toy, "at its new place")


func test_out_of_the_tree_and_back_builds_nothing() -> void:
	var view := await _view()
	view.show_town(_lots(2), 0.0, 0.0)
	var toy := _lot_id(view, 0, "Toy")
	var parent := view.get_parent()
	parent.remove_child(view)
	await settle()
	parent.add_child(view)
	await settle()
	eq(view.steps(_lots(2), 0.0, 0.0).size(), 0, "nothing to do")
	eq(_lot_id(view, 0, "Toy"), toy, "the same toy")


func _state(node: Node, drawn: Array) -> Array:
	var out: Array = [node.get_instance_id(), node.is_processing()]
	if node is Node3D:
		out.append_array([(node as Node3D).transform, (node as Node3D).visible])
	if node is CanvasItem:
		var item := node as CanvasItem
		if not item.draw.is_connected(drawn.append):
			item.draw.connect(drawn.append.bind(node.name), CONNECT_REFERENCE_COUNTED)
		out.append(item.visible)
		if node is Control:
			out.append((node as Control).get_rect())
	for child in node.get_children():
		out.append(_state(child, drawn))
	return out


func test_standing_still_writes_nothing_for_60_pictures() -> void:
	var view := await _view()
	view.prepare(_lots(4), 0.0, 0.0)
	await _finish(view)
	await settle()
	var drawn: Array = []
	var before := _state(view, drawn)
	var writes := view.signs.writes
	for i in 60:
		await tree.process_frame
	check(before.size() > 2, "the town is looked at")
	eq(_state(view, drawn), before, "no node changed")
	eq(drawn, [], "no sign drew again")
	eq(view.signs.writes, writes, "the signs were not written")
	eq(view.steps(_lots(4), 0.0, 0.0).size(), 0, "and there is nothing to do")


func test_a_step_that_ends_its_own_list_says_done_once() -> void:
	var nothing: Array[Step] = []
	for end: String in ["cancel", "run_now"]:
		var ahead := Ahead.new()
		await mount(ahead, SCREEN)
		var said: Array[String] = []
		ahead.done.connect(func() -> void: said.append(end))
		ahead.build([Step.new("x", ahead.cancel if end == "cancel" else ahead.run_now.bind(nothing))] as Array[Step])
		await settle()
		eq(said, [end] as Array[String], "done")
