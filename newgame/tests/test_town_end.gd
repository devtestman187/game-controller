## The end of the party: the champions large on the street in front of the lots, with crown and cup, and nothing that
## matters behind them; and the new reward of the moment falling inside the picture.
extends "res://tests/case.gd"

const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Moment := preload("res://scripts/town/town_moment.gd")
const Win := preload("res://scripts/town/town_moment_win.gd")
const Span := preload("res://scripts/town/town_moment_time.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")

const SCREEN := Vector2i(1280, 800)
const SCREENS: Array[Vector2i] = [Vector2i(844, 390), Vector2i(1280, 800), Vector2i(1280, 720), Vector2i(1920, 1080)]
## The share of the screen's height the page's buttons take below.
const BELOW_SHARE := 0.14
## The street's two edges, from the town's plan.
const STREET := Vector2(1.9, 5.7)


func _lot(seat: int, champion: bool) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = seat
	lot.name = "Bubbles%d" % seat
	lot.look = PlayerLook.of_seat(seat)
	lot.points = 12 if champion else 3
	lot.leads = champion
	lot.champion = champion
	for n in 4:
		lot.rewards.append(Reward.new(Message.REWARD_CUP))
	return lot


# `count` lots of which the ones named in `champions` won.
func _lots(count: int, champions: Array) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in count:
		out.append(_lot(i + 1, champions.has(i)))
	return out


func _view(lots: Array[ViewLot], size := SCREEN, below := 0.0) -> View:
	var view := View.new()
	await mount(view, size)
	view.show_town(lots, 0.0, below)
	return view


# Which lot numbers have a champion standing.
func _standing(view: View) -> Array:
	var out: Array = []
	for i in 8:
		var node := view.get_node_or_null("Built/Champ%d" % i) as Node3D
		if node != null and node.visible:
			out.append(i)
	return out


# What the node's seen meshes take on the screen.
func _on_screen(view: View, node: Node3D) -> Rect2:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var parts := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		parts.append(node)
	for part: MeshInstance3D in parts:
		if not part.is_visible_in_tree():
			continue
		for point in part.mesh.get_faces():
			var at := view.camera.unproject_position(part.global_transform * point)
			low = low.min(at)
			high = high.max(at)
	return Rect2(low, high - low)


func _cards(view: View) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in 8:
		var card := view.signs.get_node_or_null("Card%d" % i) as Control
		if card != null and card.visible:
			out.append(card.get_rect())
	return out


func test_each_champion_stands_with_crown_cup_and_arms_up() -> void:
	for case: Array in [[4, [2]], [4, [0, 3]], [4, [0, 1, 2, 3]], [8, [0, 1, 2, 3, 4, 5, 6, 7]]]:
		var view := await _view(_lots(case[0], case[1]))
		eq(_standing(view), case[1], "champions of %d lots" % case[0])
		for i: int in case[1]:
			var champ := view.get_node_or_null("Built/Champ%d" % i) as Node3D
			if champ == null:
				continue
			var crown := champ.get_node_or_null("Toy/Crown") as Node3D
			check(crown != null and crown.visible, "champion %d wears the crown" % i)
			check(champ.has_node("Cup/Mesh"), "champion %d has a cup" % i)
			var arm := champ.get_node("Toy/ArmRight") as Node3D
			check(arm.basis.y.normalized().y > 0.5, "champion %d arm up: %s" % [i, arm.basis.y])
			check(view.has_node("Built/Lot%d/Toy" % i), "lot %d keeps its own toy" % i)
			check((view.get_node("Built/Lot%d/Toy/Crown" % i) as Node3D).visible, "lot %d keeps its crown" % i)


func test_champions_stand_on_the_street_larger_than_the_lots_toys_side_by_side() -> void:
	for champions: Array in [[1], [0, 1], [0, 1, 2, 3]]:
		var view := await _view(_lots(4, champions))
		eq(_standing(view), champions, "champions")
		var last := -INF
		for i: int in _standing(view):
			var toy := view.get_node("Built/Champ%d/Toy" % i) as Node3D
			var z := toy.global_position.z
			check(z > STREET.x and z < STREET.y, "champion %d on the street: z %.2f" % [i, z])
			var own := (view.get_node("Built/Lot%d/Toy" % i) as Node3D).scale.y
			check(toy.global_basis.get_scale().y > own * 1.2, "champion %d is large: %.2f against %.2f" % [i,
				toy.global_basis.get_scale().y, own])
			var box := _on_screen(view, view.get_node("Built/Champ%d" % i))
			check(box.position.x > last, "champion %d beside the one before: %.0f after %.0f" % [i, box.position.x, last])
			last = box.end.x


func test_no_champion_covers_a_name_card_and_all_stays_in_the_picture() -> void:
	for size in SCREENS:
		var below := roundf(size.y * BELOW_SHARE)
		var free := Rect2(Vector2.ZERO, Vector2(size.x, size.y - below))
		for case: Array in [[1, [0]], [2, [0, 1]], [4, [1]], [4, [0, 3]], [4, [0, 1, 2, 3]],
				[8, [0, 1, 2, 3, 4, 5, 6, 7]]]:
			var view := await _view(_lots(case[0], case[1]), size, below)
			var who: Array = case[1]
			var said := "%s, %d lots, %d champions" % [size, case[0], who.size()]
			eq(_standing(view), case[1], said)
			var cards := _cards(view)
			eq(cards.size(), case[0], said + ": every card is shown")
			for card in cards:
				check(free.encloses(card), "%s: card %s inside %s" % [said, card, free])
			for i: int in _standing(view):
				var box := _on_screen(view, view.get_node("Built/Champ%d" % i))
				check(free.encloses(box), "%s: champion %d %s inside the picture" % [said, i, box])
				for card in cards:
					check(not box.intersects(card), "%s: champion %d %s clear of card %s" % [said, i, box, card])
			for i: int in case[0]:
				var reward := _on_screen(view, view.get_node("Built/Lot%d/Reward0" % i))
				check(free.encloses(reward), "%s: lot %d reward %s in view" % [said, i, reward])


# A sixth of a reward's box is its empty corners, which a champion may touch.
func test_champions_leave_the_newest_rewards_to_be_seen() -> void:
	for size in SCREENS:
		for champions: Array in [[1], [0, 3], [0, 1, 2, 3]]:
			var view := await _view(_lots(4, champions), size, roundf(size.y * BELOW_SHARE))
			eq(_standing(view), champions, "champions")
			for i: int in _standing(view):
				var box := _on_screen(view, view.get_node("Built/Champ%d" % i))
				for k in 4:
					var reward := _on_screen(view, view.get_node("Built/Lot%d/Reward0" % k))
					var share := box.intersection(reward).get_area() / reward.get_area()
					check(share < 1.0 / 6.0, "%s: champion %d over %.2f of lot %d's reward" % [size, i, share, k])


func _triangles(node: Node) -> int:
	if node is Node3D and not (node as Node3D).visible:
		return 0
	var sum := 0
	if node is MeshInstance3D:
		sum = (node as MeshInstance3D).mesh.get_faces().size() / 3
	if node is MultiMeshInstance3D:
		var many := (node as MultiMeshInstance3D).multimesh
		var shown := many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count
		sum = many.mesh.get_faces().size() / 3 * shown
	for child in node.get_children():
		sum += _triangles(child)
	return sum


# Each champion is a crowned toy and the light cup, nothing else; the laughing head and raised arms may add 150.
func test_a_champion_costs_no_more_than_a_crowned_toy_and_a_light_cup() -> void:
	for champions: Array in [[0], [0, 1], [0, 1, 2, 3]]:
		var view := await _view(_lots(4, champions))
		var sum := _triangles(view)
		print("town triangles, 4 rich lots, %d champions: %d" % [champions.size(), sum])
		eq(_standing(view), champions, "champions")
		for i: int in _standing(view):
			var toy := _triangles(view.get_node("Built/Lot%d/Toy" % i))
			var own := _triangles(view.get_node("Built/Champ%d" % i))
			# The lot's second reward is an older cup, so the light one.
			var cup := _triangles(view.get_node("Built/Lot%d/Reward1" % i))
			check(absi(own - toy - cup) <= 150, "champion %d: %d, toy %d, light cup %d" % [i, own, toy, cup])


func test_without_champions_again_they_are_gone_and_the_town_is_as_before() -> void:
	var view := await _view(_lots(4, []))
	var eye := view.camera.transform
	var cards := _cards(view)
	view.show_town(_lots(4, [0, 2]), 0.0, 0.0)
	eq(_standing(view), [0, 2], "champions come")
	check(not view.camera.transform.is_equal_approx(eye), "the camera makes room")
	view.show_town(_lots(4, [3]), 0.0, 0.0)
	eq(_standing(view), [3], "another champion")
	view.show_town(_lots(4, []), 0.0, 0.0)
	eq(_standing(view), [], "none")
	eq(view.camera.transform, eye, "the camera is back")
	eq(_cards(view), cards, "the cards are back")


func test_a_free_lot_is_never_a_champion() -> void:
	var lots := _lots(2, [0, 1])
	lots[1].free = true
	var view := await _view(lots)
	eq(_standing(view), [0], "only the player")


# The new reward with its stand is seen whole at every time of its fall, and still falls.
func test_the_new_reward_falls_inside_the_picture() -> void:
	for size: Vector2i in [Vector2i(844, 390), Vector2i(1280, 800), Vector2i(1920, 1080)]:
		for count: int in [1, 4]:
			for won: String in ["cup", "car", "statue:dragon", "statue:windmill"]:
				var lots := _lots(count, [])
				lots[0].rewards.append(Reward.of_text(won))
				var view := await _view(lots, size)
				var wins: Array[Win] = [Win.new(0, 7)]
				var newest := view.get_node("Built/Lot0/Reward0") as Node3D
				# Where it stands before the moment moves it.
				var rest := newest.position.y
				var moment := Moment.new(view, lots, wins, 0.0, 0.0)
				for step in moment.steps():
					step.run.call()
				var highest := 0.0
				var worst := INF
				for n in range(1, 21):
					moment.pose(Span.DROP_AT_S + Span.DROP_S * n / 20.0)
					highest = maxf(highest, newest.position.y - rest)
					worst = minf(worst, _on_screen(view, newest).position.y)
				var said := "%s, %d lots, %s" % [size, count, won]
				check(worst >= 0.0, "%s: top of the reward at %.0f px" % [said, worst])
				check(highest > 0.3, "%s: it falls, from %.2f up" % [said, highest])
