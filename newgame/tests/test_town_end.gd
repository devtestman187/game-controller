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


func test_the_champions_toy_walks_out_of_its_lot_and_comes_back_the_same() -> void:
	var view := await _view(_lots(4, []))
	var toys: Array[Node3D] = []
	for i in 4:
		toys.append(view.get_node("Built/Lot%d/Toy" % i) as Node3D)
	view.show_town(_lots(4, [0, 2]), 0.0, 0.0)
	for i in 4:
		var there := i == 1 or i == 3
		eq(toys[i].is_visible_in_tree(), there, "lot %d's toy at home" % i)
		eq((toys[i].get_node("Crown") as Node3D).is_visible_in_tree(), false, "lot %d: no crown left" % i)
	eq((view.get_node("Built/ShadeToys") as MultiMeshInstance3D).multimesh.visible_instance_count, 2,
		"shade only under the toys at home")
	view.show_town(_lots(4, []), 0.0, 0.0)
	for i in 4:
		check(view.get_node("Built/Lot%d/Toy" % i) == toys[i], "lot %d: the same toy" % i)
		check(toys[i].is_visible_in_tree(), "lot %d: the toy is back" % i)
	eq((view.get_node("Built/ShadeToys") as MultiMeshInstance3D).multimesh.visible_instance_count, 4, "shades back")


# The crown is the same mesh on both, so its height on screen measures the size. 1.5 is the owner's "large"; four
# have to share the row, where 1.35 is what fits.
func test_champions_are_large_side_by_side() -> void:
	for size in SCREENS:
		for case: Array in [[[1], 1.5], [[0, 1], 1.5], [[0, 1, 2, 3], 1.35]]:
			var champions: Array = case[0]
			var view := await _view(_lots(4, champions), size, roundf(size.y * BELOW_SHARE))
			eq(_standing(view), champions, "champions")
			var home := view.get_node("Built/Lot%d/Toy" % champions[0]) as Node3D
			home.visible = true
			var own := _on_screen(view, home.get_node("Crown") as Node3D).size.y
			var last := -INF
			for i: int in _standing(view):
				var crown := view.get_node("Built/Champ%d/Toy/Crown" % i) as Node3D
				var share := _on_screen(view, crown).size.y / own
				check(share >= case[1], "%s: champion %d of %d is %.2f times a lot toy" % [size, i, champions.size(),
					share])
				var box := _on_screen(view, view.get_node("Built/Champ%d" % i))
				check(box.position.x > last, "champion %d beside the one before: %.0f after %.0f" % [i, box.position.x,
					last])
				last = box.end.x


# "Right under the lot": a card's middle is no nearer to the camera than the street's near edge, and above the
# champion that stands in its column.
func test_the_name_cards_stay_under_their_lots_and_over_the_champions() -> void:
	for size in SCREENS:
		for champions: Array in [[1], [0, 1], [0, 1, 2, 3]]:
			var view := await _view(_lots(4, champions), size, roundf(size.y * BELOW_SHARE))
			var cards := _cards(view)
			eq(cards.size(), 4, "cards")
			for k in cards.size():
				var lot := view.get_node("Built/Lot%d/Reward0" % k) as Node3D
				var edge := view.camera.unproject_position(Vector3(lot.global_position.x, 0, STREET.y))
				check(cards[k].get_center().y <= edge.y, "%s: card %d at %.0f, street edge at %.0f" % [size, k,
					cards[k].get_center().y, edge.y])
				for i: int in _standing(view):
					var box := _on_screen(view, view.get_node("Built/Champ%d" % i))
					if box.position.x < cards[k].end.x and box.end.x > cards[k].position.x:
						check(cards[k].end.y <= box.position.y, "%s: card %d over champion %d" % [size, k, i])


func test_nothing_across_the_street_stands_before_a_champion() -> void:
	for size in SCREENS:
		for case: Array in [[4, [1]], [4, [0, 3]], [4, [0, 1, 2, 3]], [8, [0, 1, 2, 3, 4, 5, 6, 7]]]:
			var view := await _view(_lots(case[0], case[1]), size, roundf(size.y * BELOW_SHARE))
			check(not (view.get_node("Built/Pond") as Node3D).visible, "no pond under the champions")
			for i: int in _standing(view):
				var champ := view.get_node("Built/Champ%d" % i) as Node3D
				var box := _on_screen(view, champ)
				for called: String in ["Trees", "Bushes"]:
					var many := (view.get_node("Built/" + called) as MultiMeshInstance3D).multimesh
					for n in many.visible_instance_count:
						var at := many.get_instance_transform(n)
						if at.origin.z < champ.position.z:
							continue
						var low := Vector2(INF, INF)
						var high := Vector2(-INF, -INF)
						for point in many.mesh.get_faces():
							var seen := view.camera.unproject_position(at * point)
							low = low.min(seen)
							high = high.max(seen)
						check(not box.intersects(Rect2(low, high - low)), "%s: %s %d before champion %d" % [size,
							called, n, i])
	var back := await _view(_lots(4, [0]))
	back.show_town(_lots(4, []), 0.0, 0.0)
	check((back.get_node("Built/Pond") as Node3D).visible, "the pond is back")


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


# 53000 is the town's limit. A champion's cup has no car, so it is cheaper than the light cup of the lots.
func test_the_town_with_champions_stays_inside_its_triangles() -> void:
	for champions: Array in [[0], [0, 1], [0, 1, 2, 3]]:
		var view := await _view(_lots(4, champions))
		var sum := _triangles(view)
		print("town triangles, 4 rich lots, %d champions: %d" % [champions.size(), sum])
		check(sum <= 53000, "%d champions: %d triangles" % [champions.size(), sum])
		eq(_standing(view), champions, "champions")
		for i: int in _standing(view):
			# The lot's second reward is an older cup, so the light one.
			var light := _triangles(view.get_node("Built/Lot%d/Reward1" % i))
			var cup := _triangles(view.get_node("Built/Champ%d/Cup" % i))
			check(cup < light * 3 / 4, "champion %d's cup: %d, a light cup %d" % [i, cup, light])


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
