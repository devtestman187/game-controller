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
const Parts := preload("res://scripts/party/screens/party_parts.gd")

const SCREEN := Vector2i(1280, 800)
const SCREENS: Array[Vector2i] = [Vector2i(844, 390), Vector2i(1280, 800), Vector2i(1280, 720), Vector2i(1920, 1080)]
## The share of the screen's height the page's buttons take below.
const BELOW_SHARE := 0.14
## The street's two edges, from the town's plan.
const STREET := Vector2(1.9, 5.7)
## The title of the end page, as shares of the screen: from 2% to 10% down, 54% wide, centered.
const TITLE := Rect2(0.23, 0.02, 0.54, 0.08)
## Points of a toy's face, in the toy's units: between the eyes, both sides, the mouth and the brow.
const FACE: Array[Vector3] = [Vector3(0, 2.1, 0.95), Vector3(-0.6, 2.1, 0.75), Vector3(0.6, 2.1, 0.75),
	Vector3(0, 1.65, 0.9), Vector3(0, 2.55, 0.9)]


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


func test_champions_stand_side_by_side_in_seat_order() -> void:
	for size in SCREENS:
		for champions: Array in [[0, 1], [0, 1, 2, 3]]:
			var view := await _view(_lots(4, champions), size, roundf(size.y * BELOW_SHARE))
			eq(_standing(view), champions, "champions")
			var last := -INF
			for i: int in _standing(view):
				var box := _on_screen(view, view.get_node("Built/Champ%d" % i))
				check(box.position.x > last, "champion %d beside the one before: %.0f after %.0f" % [i, box.position.x,
					last])
				last = box.end.x


# The champion's own lot has no card: theirs hangs just under their feet. The others' stay by their toys.
func test_a_champions_card_is_just_under_their_feet_and_the_others_by_their_lots() -> void:
	for size in SCREENS:
		for champions: Array in [[1], [0, 3], [0, 1, 2, 3]]:
			var view := await _view(_named(4, champions), size, _below(size))
			eq(_cards(view).size(), 4, "cards")
			for i in 4:
				var card := (view.signs.get_node("Card%d" % i) as Control).get_rect()
				var said := "%s, champions %s, card %d %s" % [size, champions, i, card]
				if not champions.has(i):
					var toy := view.get_node("Built/Lot%d/Toy" % i) as Node3D
					var home := view.camera.unproject_position(toy.global_position)
					var top := card.position + Vector2(card.size.x * 0.5, 0)
					check(top.distance_to(home) < size.y * 0.25, "%s by its toy at %s" % [said, home])
					continue
				var feet := view.camera.unproject_position((view.get_node("Built/Champ%d" % i) as Node3D).position)
				check(card.position.x < feet.x and card.end.x > feet.x, "%s under the feet at %s" % [said, feet])
				var drop := card.position.y - feet.y
				check(drop > 0.0 and drop < size.y * 0.13, "%s: %.0f under the feet" % [said, drop])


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
				box = _on_screen(view, view.get_node("Built/Champ%d/Toy" % i))
				for card in cards:
					check(not box.intersects(card), "%s: champion %d %s clear of card %s" % [said, i, box, card])
			for i: int in case[0]:
				var reward := _on_screen(view, view.get_node("Built/Lot%d/Reward0" % i))
				check(free.encloses(reward), "%s: lot %d reward %s in view" % [said, i, reward])


# They may cover a reward partly: a third of another player's newest one is always seen.
func test_champions_leave_the_others_newest_rewards_to_be_seen() -> void:
	for size in SCREENS:
		for champions: Array in [[1], [0, 3]]:
			var view := await _view(_lots(4, champions), size, _below(size))
			eq(_standing(view), champions, "champions")
			for i: int in _standing(view):
				var box := _on_screen(view, view.get_node("Built/Champ%d/Toy" % i))
				for k in 4:
					if champions.has(k):
						continue
					var reward := _on_screen(view, view.get_node("Built/Lot%d/Reward0" % k))
					var share := box.intersection(reward).get_area() / reward.get_area()
					check(share < 2.0 / 3.0, "%s: champion %d over %.2f of lot %d's reward" % [size, i, share, k])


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


# 53000 is the town's limit. One or two champions hold the lots' own cup, with its car and toy; more hold the plain
# one, which is cheaper than the light cup of the lots.
func test_the_town_with_champions_stays_inside_its_triangles() -> void:
	for champions: Array in [[0], [0, 1], [0, 1, 2], [0, 1, 2, 3]]:
		var view := await _view(_lots(4, champions))
		var sum := _triangles(view)
		print("town triangles, 4 rich lots, %d champions: %d" % [champions.size(), sum])
		check(sum <= 53000, "%d champions: %d triangles" % [champions.size(), sum])
		eq(_standing(view), champions, "champions")
		for i: int in _standing(view):
			var cup := _triangles(view.get_node("Built/Champ%d/Cup" % i))
			if champions.size() <= 2:
				eq(cup, _triangles(view.get_node("Built/Lot%d/Reward0" % i)), "champion %d's cup is the lots' own" % i)
				continue
			# The lot's second reward is an older cup, so the light one.
			var light := _triangles(view.get_node("Built/Lot%d/Reward1" % i))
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


# What the end page keeps under the picture: everything from its main button's top down.
func _below(size: Vector2i) -> float:
	return size.y - Parts.main_rect(Rect2(Vector2.ZERO, size)).position.y


func _named(count: int, champions: Array) -> Array[ViewLot]:
	var out := _lots(count, champions)
	for lot in out:
		lot.name = "WWWWWWWWWW"
	return out


# From the feet to the crown's top, as a share of the screen's height.
func _height_share(view: View, i: int, size: Vector2i) -> float:
	var champ := view.get_node("Built/Champ%d" % i) as Node3D
	var crown := _on_screen(view, champ.get_node("Toy/Crown") as Node3D)
	return (view.camera.unproject_position(champ.position).y - crown.position.y) / size.y


# Each case: lots, champions, the most share of the height, and the least on a 16:9 screen, on a 16:10 tablet and on
# the phone. 16:9 and 8 lots: main's ruling; tablet and phone: what was reached when it was made, to a whole percent.
# A champion at the row's end, or more than four on 8 lots, comes out smaller and is not held to these.
func test_champions_are_the_big_moment() -> void:
	for size in SCREENS:
		var column := 3 if size.x * 9 == size.y * 16 else (4 if size == SCREEN else 5)
		for case: Array in [[1, [0], 0.50, 0.42, 0.45, 0.45], [2, [0], 0.50, 0.42, 0.45, 0.45],
				[2, [0, 1], 0.42, 0.34, 0.40, 0.40], [4, [1], 0.50, 0.42, 0.42, 0.42],
				[4, [0, 3], 0.42, 0.34, 0.30, 0.40], [4, [0, 1, 2, 3], 0.42, 0.26, 0.26, 0.32],
				[8, [3], 0.50, 0.22, 0.23, 0.30]]:
			var view := await _view(_lots(case[0], case[1]), size, _below(size))
			for i: int in case[1]:
				var share := _height_share(view, i, size)
				check(share >= case[column] and share <= case[2], "%s, %d lots, champions %s: %.3f of the height, not %s to %s"
					% [size, case[0], case[1], share, case[column], case[2]])


func test_champions_stand_on_the_street_and_no_green_lies_before_them() -> void:
	for case: Array in [[1, [0]], [4, [0, 3]], [8, [3]]]:
		var view := await _view(_lots(case[0], case[1]))
		for i: int in case[1]:
			var at := (view.get_node("Built/Champ%d" % i) as Node3D).position
			check(at.z > STREET.x and at.z < STREET.y and absf(at.y) < 0.1, "champion %d's feet at %s" % [i, at])
		for called: String in ["Trees", "Bushes"]:
			var many := (view.get_node("Built/" + called) as MultiMeshInstance3D).multimesh
			for n in many.visible_instance_count:
				var z := many.get_instance_transform(n).origin.z
				check(z < STREET.x, "%s %d before the champions, at z %.1f" % [called, n, z])
		check(view.has_node("Built/Square") and (view.get_node("Built/Square") as Node3D).visible, "a paved square")
	var back := await _view(_lots(4, [0]))
	back.show_town(_lots(4, []), 0.0, 0.0)
	check(back.has_node("Built/Square") and not (back.get_node("Built/Square") as Node3D).visible, "the green is back")


func test_nothing_of_a_champion_and_no_card_lies_under_the_pages_things() -> void:
	for size in SCREENS:
		var area := Rect2(Vector2.ZERO, size)
		var page: Array[Rect2] = [Rect2(TITLE.position * area.size, TITLE.size * area.size), Parts.flat_rect(area),
			Parts.corner_rect(area)]
		for case: Array in [[1, [0]], [2, [0]], [4, [1]], [4, [0, 3]], [4, [0, 1, 2, 3]], [8, [3]]]:
			var view := await _view(_named(case[0], case[1]), size, _below(size))
			var things := _cards(view)
			for i: int in case[1]:
				things.append(_on_screen(view, view.get_node("Built/Champ%d/Toy" % i)))
				things.append(_on_screen(view, view.get_node("Built/Champ%d/Cup" % i)))
			for thing in things:
				for box in page:
					check(not thing.intersects(box), "%s, %d lots, champions %s: %s under the page's %s" % [size, case[0],
						case[1], thing, box])


# Whether a triangle of a champion, nearer to the camera than the point, lies over the point on the screen.
func _covers(view: View, champ: Node3D, point: Vector3) -> bool:
	var camera := view.camera
	var seen := camera.unproject_position(point)
	var far := camera.global_position.distance_to(point)
	for part: MeshInstance3D in champ.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or part.name == &"Shade":
			continue
		var faces := part.mesh.get_faces()
		for n in range(0, faces.size(), 3):
			var a := part.global_transform * faces[n]
			if camera.global_position.distance_to(a) >= far:
				continue
			if Geometry2D.point_is_inside_triangle(seen, camera.unproject_position(a),
					camera.unproject_position(part.global_transform * faces[n + 1]),
					camera.unproject_position(part.global_transform * faces[n + 2])):
				return true
	return false


func test_no_champion_and_no_card_covers_another_players_face() -> void:
	for size in SCREENS:
		for case: Array in [[2, [0]], [4, [1]], [4, [2]], [4, [0, 3]], [4, [1, 2]], [8, [3]]]:
			var view := await _view(_named(case[0], case[1]), size, _below(size))
			var won: Array = case[1]
			for k: int in case[0]:
				if won.has(k):
					continue
				var toy := view.get_node("Built/Lot%d/Toy" % k) as Node3D
				for spot in FACE:
					var point := toy.global_transform * spot
					var said := "%s, %d lots, champions %s: face of lot %d" % [size, case[0], case[1], k]
					for i: int in case[1]:
						check(not _covers(view, view.get_node("Built/Champ%d" % i), point), "%s under champion %d" % [said, i])
					for card in _cards(view):
						check(not card.has_point(view.camera.unproject_position(point)), "%s under a card %s" % [said, card])


# A node made and never put in the tree stays for good: the engine names it only at exit.
func test_preparing_a_town_with_champions_leaves_no_node_behind() -> void:
	# What the tests before this one left to be freed goes first.
	await settle()
	for champions: Array in [[1], [0, 3], [0, 1, 2, 3]]:
		var before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		var view := View.new()
		await mount(view, SCREEN)
		view.show_town(_lots(4, champions), 0.0, 0.0)
		await settle()
		unmount()
		await settle()
		var after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		eq(after, before, "orphan nodes after %d champions" % champions.size())
