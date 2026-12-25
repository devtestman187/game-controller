## The town put together from a list of lots: each lot's things in its own holder, the camera and signs as told, the
## whole town within the triangle limit.
extends "res://tests/case.gd"

const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Layout := preload("res://scripts/town/town_layout.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")

const SCREEN := Vector2i(1280, 720)
## From the job: 4 lots with the richest party.
const MOST_TRIANGLES := 53000
const NAMES: Array[String] = ["Ada", "Ben", "Cy", "Dot", "Eve", "Fay", "Gus", "Hal"]


func _lot(seat: int, cups := 0) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = seat
	lot.name = NAMES[seat - 1]
	lot.look = PlayerLook.of_seat(seat)
	for i in cups:
		lot.rewards.append(Reward.new(Message.REWARD_CUP))
	return lot


func _lots(count: int, cups: int) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in count:
		out.append(_lot(i + 1, cups))
	return out


func _view(lots: Array[ViewLot], above := 0.0, below := 0.0) -> View:
	var view := View.new()
	await mount(view, SCREEN)
	view.show_town(lots, above, below)
	return view


func _node(view: View, path: String) -> Node3D:
	var node := view.find_child(path.get_slice("/", 0), true, false) as Node3D
	if node != null and path.contains("/"):
		node = node.get_node_or_null(path.get_slice("/", 1)) as Node3D
	check(node != null, "the town has " + path)
	return node if node != null else Node3D.new()


func _names(view: View, holder: String) -> Array[String]:
	var out: Array[String] = []
	for child in _node(view, holder).get_children():
		out.append(String(child.name))
	out.sort()
	return out


func _triangles(node: Node) -> int:
	var sum := 0
	if node is MeshInstance3D and (node as MeshInstance3D).is_visible_in_tree():
		sum += (node as MeshInstance3D).mesh.get_faces().size() / 3
	if node is MultiMeshInstance3D:
		var many := (node as MultiMeshInstance3D).multimesh
		var shown := many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count
		sum += many.mesh.get_faces().size() / 3 * shown
	for child in node.get_children():
		sum += _triangles(child)
	return sum


func test_each_lot_holds_its_own_toy_and_rewards_at_the_layouts_places() -> void:
	var lots := _lots(2, 0)
	lots[1] = _lot(2, 6)
	var view := await _view(lots)
	eq(_names(view, "Lot0"), ["Reward0", "Toy"], "no win: a stand and the toy")
	eq(_names(view, "Lot1"), ["Reward0", "Reward1", "Reward2", "Reward3", "Toy"], "six cups: four stand")
	var at := Layout.new(2).lots[1]
	eq(_node(view, "Lot1/Reward0").position, at.newest, "the newest")
	eq(_node(view, "Lot1/Reward1").position, at.older[0], "the one before")
	eq(_node(view, "Lot1/Reward0").scale, Vector3.ONE * at.newest_scale, "the newest is big")
	eq(_node(view, "Lot1/Toy").position, at.toy, "the toy")
	eq(_node(view, "Lot0/Reward0").position, Layout.new(2).lots[0].newest, "the empty stand")


func test_a_free_lot_has_only_a_stand_and_no_card() -> void:
	var lots := _lots(3, 0)
	lots[2].free = true
	var view := await _view(lots)
	eq(_names(view, "Lot2"), ["Reward0"], "a stand alone")
	var card := view.signs.get_node_or_null("Card2") as Control
	check(card == null or not card.visible, "no card for a free lot")
	check(view.signs.get_node_or_null("Card1") != null, "the others have one")


func test_cheers_raise_the_arms_and_away_turns_the_toy_gray() -> void:
	var lots := _lots(3, 0)
	lots[1].cheers = true
	lots[2].here = false
	var view := await _view(lots)
	var down := (_node(view, "Lot0/Toy").get_node("ArmLeft") as Node3D).transform.basis.y.y
	var up := (_node(view, "Lot1/Toy").get_node("ArmLeft") as Node3D).transform.basis.y.y
	check(down < 0.0 and up > 0.0, "arms: %s and %s" % [down, up])
	var body := (_node(view, "Lot2/Toy").get_node("Body") as MeshInstance3D).mesh as ArrayMesh
	var strongest := 0.0
	for color: Color in body.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		strongest = maxf(strongest, color.s)
	check(strongest < 0.01, "gray all over: %s" % strongest)


func test_the_camera_leaves_the_room_it_is_told() -> void:
	var view := await _view(_lots(4, 0), 180.0, 120.0)
	eq(view.camera.transform, Layout.new(4).camera(Vector2(SCREEN), 180.0, 120.0), "the layout's camera")
	eq(view.camera.fov, Layout.FOV_DEG, "its angle")
	check(view.camera.current, "it looks")


func test_the_signs_say_what_the_data_says() -> void:
	var lots := _lots(2, 0)
	lots[0].points = 3
	lots[0].leads = true
	lots[1].points = 9
	lots[1].rewards = _lot(2, 6).rewards
	var view := await _view(lots)
	eq((view.signs.get_node_or_null("Card1/Points") as Label).text if view.signs.has_node("Card1") else "", "9", "points")
	var crowns: Array[Node3D] = []
	for i in 2:
		crowns.append(view.get_node_or_null("Built/Lot%d/Toy/Crown" % i) as Node3D)
	check(crowns[0] != null and crowns[0].visible and crowns[1] != null and not crowns[1].visible,
		"the lead is the data's, not the points'")
	eq((view.signs.get_node_or_null("More1/Text") as Label).text if view.signs.has_node("More1") else "", "+2", "no room")


func test_one_lot_alone_is_a_town_for_a_phone() -> void:
	var view := await _view(_lots(1, 2))
	eq(_names(view, "Lot0"), ["Reward0", "Reward1", "Toy"], "its things")
	check(view.find_child("Lot1", true, false) == null, "no other lot")
	eq(view.camera.transform, Layout.new(1).camera(Vector2(SCREEN), 0.0, 0.0), "framed alone")


func test_shown_again_the_town_is_the_new_data_only() -> void:
	var view := await _view(_lots(4, 4))
	view.show_town(_lots(2, 0), 0.0, 0.0)
	eq(_names(view, "Lot0"), ["Reward0", "Toy"], "the old rewards are gone")
	check(view.find_child("Lot2", true, false) == null, "and the old lots")


func test_the_steps_fill_a_lot_without_touching_another() -> void:
	var view := View.new()
	await mount(view, SCREEN)
	var seen: Dictionary = {}
	for step in view.steps(_lots(2, 2), 0.0, 0.0):
		var before := _count(view, "Lot0") + _count(view, "Lot1")
		var first := _count(view, "Lot0")
		var second := _count(view, "Lot1")
		step.run.call()
		check(_count(view, "Lot0") == first or _count(view, "Lot1") == second, "one lot a step: " + step.kind)
		if _count(view, "Lot0") + _count(view, "Lot1") > before:
			seen[step.kind] = int(seen.get(step.kind, 0)) + 1
	eq(seen, {"reward": 4, "toy": 2}, "one step for each thing")


func _count(view: View, holder: String) -> int:
	var node := view.find_child(holder, true, false)
	return node.get_child_count() if node != null else 0


func test_four_lots_with_the_richest_party_stay_within_the_triangle_limit() -> void:
	for count: int in [1, 4, 8]:
		var view := await _view(_lots(count, 4))
		var sum := _triangles(view)
		print("town triangles, %d lots with four cups each: %d" % [count, sum])
		if count == 4:
			# A full cup alone is over 1000, so less than this means parts are missing.
			check(sum > 20000, "a whole town: %d" % sum)
			check(sum <= MOST_TRIANGLES, "%d of at most %d" % [sum, MOST_TRIANGLES])
