## The town prepared again before it is done, or with a changed party: it ends as one prepare() alone would.
extends "res://tests/case.gd"

const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const State := preload("res://tests/town_state.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")

const SCREEN := Vector2i(1280, 720)
const NAMES: Array[String] = ["Ada", "Ben", "Cy", "Dot"]


func _lot(seat: int) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = seat
	lot.name = NAMES[seat - 1]
	lot.look = PlayerLook.of_seat(seat)
	lot.points = seat
	return lot


func _won(lot: ViewLot, kinds: Array) -> ViewLot:
	for kind: String in kinds:
		lot.rewards.append(Reward.new(kind, "windmill" if kind == Message.REWARD_STATUE else ""))
	return lot


# One lot for each seat named, each with its own rewards, the same wherever that player stands.
func _lots(seats: Array) -> Array[ViewLot]:
	var kinds: Array = [[Message.REWARD_STATUE, Message.REWARD_CUP], [Message.REWARD_CAR], [],
		[Message.REWARD_CUP, Message.REWARD_STATUE, Message.REWARD_CAR]]
	var out: Array[ViewLot] = []
	for seat: int in seats:
		out.append(_won(_lot(seat), kinds[seat - 1]))
	return out


func _view() -> View:
	var view := View.new()
	await mount(view, SCREEN)
	return view


# What stands after one show of `lots`, over `before` if given.
func _alone(lots: Array[ViewLot], before: Array[ViewLot] = []) -> Dictionary:
	var view := await _view()
	if not before.is_empty():
		view.show_town(before, 0.0, 0.0)
	view.prepare(lots, 0.0, 0.0)
	State.run(view)
	var out := State.of(view)
	unmount()
	return out


# prepare(first), stopped after each of its steps in turn, then prepare(then): each time as `then` alone.
func _twice(before: Array[ViewLot], first: Array[ViewLot], then: Array[ViewLot], said: String) -> void:
	var want := await _alone(then, before)
	var done := 0
	while true:
		var view := await _view()
		if not before.is_empty():
			view.show_town(before, 0.0, 0.0)
		var told: Array[int] = []
		view.ahead.done.connect(func() -> void: told.append(1))
		view.prepare(first, 0.0, 0.0)
		State.run(view, done)
		var finished := not view.ahead.is_processing()
		var kept := _standing(view, then)
		told.clear()
		view.prepare(then, 0.0, 0.0)
		State.run(view)
		var wrong := State.differences(State.of(view), want)
		for i: int in kept:
			if view.get_node("Built/Lot%d" % i).get_instance_id() != kept[i]:
				wrong.append("lot %d built again" % i)
		if told.size() != 1:
			wrong.append("done %d times" % told.size())
		unmount()
		if not wrong.is_empty():
			eq(wrong, [] as Array[String], "%s, again after %d steps" % [said, done])
			return
		if finished:
			break
		done += 1
	check(done > 0, said + ": stopped at %d places" % done)


# The finished lots that already show what `then` asks: by number, the holder.
func _standing(view: View, then: Array[ViewLot]) -> Dictionary:
	var fresh := {}
	for i in then.size():
		var holder := view.get_node_or_null("Built/Lot%d" % i)
		if holder != null and holder.has_meta("stands") and holder.get_meta("stands") == _key(then[i]):
			fresh[i] = holder.get_instance_id()
	return fresh


# What a finished holder is marked with, written out from the town's rule: look, here, cheers and the rewards.
func _key(lot: ViewLot) -> Array:
	var won: Array = []
	for reward in lot.rewards:
		won.append([reward.kind, reward.puzzle])
	return [lot.look.color, lot.look.hat, lot.here, lot.cheers, won]


func test_the_same_lots_again_at_every_step_of_a_first_build() -> void:
	await _twice([], _lots([1, 2, 3]), _lots([1, 2, 3]), "first build, the same")


func test_changed_lots_again_at_every_step_of_a_first_build() -> void:
	var then := _lots([1, 4])
	then[0].champion = true
	await _twice([], _lots([1, 2, 3]), then, "first build, changed")


func test_the_same_lots_again_at_every_step_of_a_change() -> void:
	var first := _lots([1, 2, 4])
	first[1].points = 9
	first[1].champion = true
	await _twice(_lots([1, 2]), first, first, "change, the same")


func test_back_to_what_stood_at_every_step_of_a_change() -> void:
	var first := _lots([1, 2, 4])
	first[1].points = 9
	first[1].champion = true
	await _twice(_lots([1, 2]), first, _lots([1, 2]), "change, taken back")


func test_points_taken_back_at_every_step() -> void:
	var first := _lots([1, 2])
	first[1].points = 9
	await _twice(_lots([1, 2]), first, _lots([1, 2]), "points taken back")


func _ids(view: View, lot: int) -> Array[int]:
	var out: Array[int] = []
	for node: Node in view.get_node("Built/Lot%d" % lot).find_children("*", "Node3D", true, false):
		out.append(node.get_instance_id())
	return out


# Whether any corner of any mesh under the node is painted `ink`, or a statue's paint is told that winner color.
func _painted(node: Node, ink: Color) -> bool:
	if node is MeshInstance3D:
		var part := node as MeshInstance3D
		if part.material_override is ShaderMaterial:
			var told: Variant = (part.material_override as ShaderMaterial).get_shader_parameter("winner")
			return told == Vector4(ink.r, ink.g, ink.b, ink.a)
		var colors: PackedColorArray = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for color in colors:
			# Vertex colors are kept in 8 bits a channel.
			if absf(color.r - ink.r) < 0.01 and absf(color.g - ink.g) < 0.01 and absf(color.b - ink.b) < 0.01:
				return true
	return node.get_children().any(func(child: Node) -> bool: return _painted(child, ink))


func test_another_color_and_hat_rebuild_that_lot_alone_with_statue_and_cup() -> void:
	var view := await _view()
	var lots := _lots([1, 2])
	view.show_town(lots, 0.0, 0.0)
	var old_ink := lots[0].look.ink()
	var mine := _ids(view, 0)
	var others := _ids(view, 1)
	var changed := _lots([1, 2])
	changed[0].look = PlayerLook.new(6, PlayerLook.of_seat(8).hat)
	view.prepare(changed, 0.0, 0.0)
	State.run(view)
	eq(_ids(view, 1), others, "the other lot's nodes")
	check(_ids(view, 0).all(func(id: int) -> bool: return not mine.has(id)), "lot 0 is all new")
	var ink := changed[0].look.ink()
	for part: String in ["Toy", "Reward0", "Reward1"]:
		var node := view.get_node("Built/Lot0/" + part)
		check(_painted(node, ink), part + " in the new color")
		check(not _painted(node, old_ink), part + " not in the old color")
	eq(State.differences(State.of(view), await _alone(changed)), [] as Array[String], "as built from nothing")


func test_a_middle_player_leaves_and_the_later_lots_move_up() -> void:
	var view := await _view()
	view.show_town(_lots([1, 2, 3, 4]), 0.0, 0.0)
	var gone := PlayerLook.of_seat(2).ink()
	view.prepare(_lots([1, 3, 4]), 0.0, 0.0)
	State.run(view)
	eq(State.differences(State.of(view), await _alone(_lots([1, 3, 4]))), [] as Array[String], "as from nothing")
	# Cy at lot 1 has no reward: only the empty stand. Dot at lot 2 has three.
	eq([view.get_node("Built/Lot1").get_child_count(), view.get_node("Built/Lot2").get_child_count()], [2, 4],
		"each lot's own things")
	check(not view.has_node("Built/Lot3"), "no fourth lot")
	check(not _painted(view.get_node("Built/Lot1"), gone), "nothing of who left")


func test_a_lot_becomes_free_in_place() -> void:
	var view := await _view()
	view.show_town(_lots([1, 2, 4]), 0.0, 0.0)
	var others := [_ids(view, 0), _ids(view, 2)]
	var lots := _lots([1, 2, 4])
	lots[1] = ViewLot.new()
	lots[1].free = true
	view.prepare(lots, 0.0, 0.0)
	State.run(view)
	eq([_ids(view, 0), _ids(view, 2)], others, "the others' nodes")
	eq(view.get_node("Built/Lot1").get_child_count(), 1, "the wooden stand alone")
	check(not (view.signs.get_node("Card1") as Control).visible, "no card")
	eq(State.differences(State.of(view), await _alone(lots)), [] as Array[String], "as built from nothing")
