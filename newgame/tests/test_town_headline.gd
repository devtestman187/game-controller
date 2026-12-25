extends "res://tests/case.gd"

## The words of the moment after a game: who won what, where they stand and when they are seen.

const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Moment := preload("res://scripts/town/town_moment.gd")
const Win := preload("res://scripts/town/town_moment_win.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")
const Readability := preload("res://tests/readability.gd")
const BoardPage := preload("res://scripts/party/screens/board_page.gd")

const SCREENS: Array[Vector2i] = [Vector2i(844, 390), Vector2i(1280, 800), Vector2i(1280, 720), Vector2i(1920, 1080)]
const WIDE_NAME := "WWWWWWWWWW"
const KINDS: Array[String] = [Message.REWARD_CUP, Message.REWARD_CAR, Message.REWARD_STATUE]
## The drop starts at 1.4 + 0.8 s and the way back at 2.2 + 1 + 2.6 + 0.8 s (the job's spans).
const DROP_AT_S := 2.2
const BACK_AT_S := 6.6
## A fade of 0.4 s (24 pictures), eased: at most 1.5 / 24 a picture, and about 0.005 in the first one.
const ALPHA_STEP := 0.07
const GONE_ALPHA := 0.02


func _lots(count: int, kind: String, named: String) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in count:
		var lot := ViewLot.new()
		lot.seat = i + 1
		lot.name = named
		lot.look = PlayerLook.of_seat(i + 1)
		lot.points = 12
		lot.cheers = true
		for won: String in [Message.REWARD_CUP, kind]:
			lot.rewards.append(Reward.new(won, "windmill" if won == Message.REWARD_STATUE else ""))
		out.append(lot)
	return out


func _moment(view: View, lots: Array[ViewLot], winners: Array[int]) -> Moment:
	var wins: Array[Win] = []
	for i in winners:
		wins.append(Win.new(i, 7))
	var moment := Moment.new(view, lots, wins, 0.0, 0.0)
	for step in moment.steps():
		step.run.call()
	moment.pose(0.0)
	return moment


func _town(lots: Array[ViewLot], size: Vector2i) -> View:
	var view := View.new()
	await mount(view, size)
	view.show_town(lots, 0.0, 0.0)
	return view


func _headlines(view: View) -> Array[Control]:
	var out: Array[Control] = []
	for node: Node in view.signs.find_children("Headline*", "Control", false, false):
		out.append(node as Control)
	return out


func _seen_headlines(view: View) -> Array[Control]:
	return _headlines(view).filter(func(c: Control) -> bool: return c.visible)


func _said(headline: Control) -> String:
	return (headline.get_node("Words") as Label).text.replace("\n", " ")


# Where a thing's meshes are on the screen: the box around the corners of each mesh's own box.
func _on_screen(view: View, node: Node3D) -> Rect2:
	var box := Rect2(view.camera.unproject_position(node.global_position), Vector2.ZERO)
	var parts := node.find_children("*", "MeshInstance3D", true, false)
	parts.append(node)
	for part: Node in parts:
		var mesh := part as MeshInstance3D
		if mesh == null or not mesh.is_visible_in_tree():
			continue
		for n in 8:
			box = box.expand(view.camera.unproject_position(mesh.global_transform * mesh.get_aabb().get_endpoint(n)))
	return box


func test_the_words_name_the_winner_and_a_trophy_or_a_statue() -> void:
	var want: Array[String] = ["Ada won a trophy!", "Ada won a trophy!", "Ada won a statue!"]
	for n in KINDS.size():
		var lots := _lots(4, KINDS[n], "Ada")
		var view: View = await _town(lots, SCREENS[2])
		var moment := _moment(view, lots, [0])
		moment.pose(4.0)
		var seen := _seen_headlines(view)
		eq(seen.size(), 1, KINDS[n] + ": one headline")
		if seen.size() == 1:
			eq(_said(seen[0]), want[n], KINDS[n])


func test_it_is_seen_from_the_drop_until_the_way_back_and_gone_after_finish() -> void:
	var lots := _lots(4, Message.REWARD_CUP, "Ada")
	var view: View = await _town(lots, SCREENS[2])
	var moment := _moment(view, lots, [0])
	for case: Array in [[0.0, 0], [1.0, 0], [DROP_AT_S - 0.01, 0], [DROP_AT_S + 0.5, 1], [4.0, 1],
			[BACK_AT_S - 0.5, 1], [BACK_AT_S + 0.01, 0], [8.0, 0]]:
		moment.pose(case[0])
		eq(_seen_headlines(view).size(), case[1], "headlines at %.2f s" % case[0])
	moment.pose(4.0)
	moment.finish()
	moment.pose(4.0)
	eq(_headlines(view).size(), 0, "gone after finish")


func test_it_stays_put_and_only_fades_from_picture_to_picture() -> void:
	var lots := _lots(4, Message.REWARD_STATUE, "Ada")
	var view: View = await _town(lots, SCREENS[2])
	var moment := _moment(view, lots, [0])
	var alpha := 0.0
	var at := Rect2()
	var full := 0
	var worst: Array[String] = []
	for n in 481:
		var time := n / 60.0
		moment.pose(time)
		var seen := _seen_headlines(view)
		var now := 0.0 if seen.is_empty() else seen[0].modulate.a
		if absf(now - alpha) > ALPHA_STEP or (alpha == 0.0 and now > GONE_ALPHA):
			worst.append("alpha %f to %f at %f" % [alpha, now, time])
		if not seen.is_empty():
			if alpha > 0.0 and seen[0].get_global_rect() != at:
				worst.append("moves at %f" % time)
			at = seen[0].get_global_rect()
		full += 1 if now == 1.0 else 0
		alpha = now
	eq(worst.slice(0, 3), [], "fades and does not move")
	check(full > 200, "fully seen for most of 4.4 s (264 pictures), was %d" % full)


func test_it_is_readable_and_covers_no_toy_reward_or_card_of_the_winner() -> void:
	for size: Vector2i in SCREENS:
		for named: String in ["Ada", WIDE_NAME]:
			for kind: String in KINDS:
				var said := "%s %s %s" % [size, named, kind]
				var lots := _lots(1 if size.y < 600 else 4, kind, named)
				var view: View = await _town(lots, size)
				var moment := _moment(view, lots, [0])
				moment.pose(4.0)
				var seen := _seen_headlines(view)
				eq(seen.size(), 1, said + ": shown")
				if seen.size() == 1:
					var faults: Array = Readability.check(view, Vector2(size)).faults
					eq(faults.filter(func(f: String) -> bool: return f.begins_with("Words:")), [], said)
					_check_covers_nothing(view, moment, seen[0], said)
				view.queue_free()


func _check_covers_nothing(view: View, moment: Moment, headline: Control, said: String) -> void:
	var box := headline.get_global_rect()
	var worst: Array[String] = []
	for n in 45:
		var time := DROP_AT_S + n * 0.1
		moment.pose(time)
		var things := {"card": (view.signs.get_node("Card0") as Control).get_global_rect()}
		for part: String in ["Toy", "Reward0"]:
			var node := view.get_node("Built/Lot0/" + part) as Node3D
			if node.visible:
				things[part] = _on_screen(view, node)
		for part: String in things:
			if box.intersects(things[part]):
				worst.append("%s at %.1f: %s over %s" % [part, time, box, things[part]])
	eq(worst.slice(0, 2), [], said)


func test_the_words_keep_clear_of_the_others_where_they_can_and_are_still_said_where_not() -> void:
	# As the game has it: the room the board keeps free above and below, on a TV.
	var room := BoardPage.room_of(Rect2(Vector2.ZERO, SCREENS[3]), SCREENS[3].y, false)
	var lots := _lots(4, Message.REWARD_STATUE, "Mia")
	var view: View = await _town(lots, SCREENS[3])
	view.show_town(lots, room.x, room.y)
	for winner in 4:
		var moment := Moment.new(view, lots, [Win.new(winner, 7)] as Array[Win], room.x, room.y)
		for step in moment.steps():
			step.run.call()
		moment.pose(4.0)
		var seen := _seen_headlines(view)
		eq(seen.size(), 1, "%d: shown" % winner)
		# The outer lots have open street beside them; the middle two have a neighbour on both sides and no such place.
		for headline: Control in seen:
			for lot in 4:
				if lot == winner or winner in [1, 2]:
					continue
				for part: String in ["Toy", "Reward0"]:
					var node := view.get_node("Built/Lot%d/%s" % [lot, part]) as Node3D
					check(not headline.get_global_rect().intersects(_on_screen(view, node)),
						"%d: the words over %d %s" % [winner, lot, part])
		moment.finish()


func test_several_winners_get_one_each_by_their_own_lot_or_none() -> void:
	for case: Array in [[SCREENS[3], 2, [0, 1], "Ada"], [SCREENS[3], 4, [0, 3], "Ada"],
			[SCREENS[0], 8, [0, 1, 2, 3, 4, 5, 6, 7], WIDE_NAME]]:
		var said := str(case)
		var winners: Array[int] = []
		winners.assign(case[2])
		var lots := _lots(case[1], Message.REWARD_CUP, case[3])
		var view: View = await _town(lots, case[0])
		var moment := _moment(view, lots, winners)
		moment.pose(4.0)
		var seen := _seen_headlines(view)
		# Eight of ten W on a phone cannot stand side by side: over 200 px each, 844 px wide.
		if winners.size() == 8:
			eq(seen.size(), 0, said + ": none")
		else:
			eq(seen.size(), winners.size(), said + ": one each")
		for k in seen.size():
			var box := seen[k].get_global_rect()
			var own := String(seen[k].name).trim_prefix("Headline").to_int()
			for lot in winners:
				var toy := view.get_node("Built/Lot%d/Toy" % lot) as Node3D
				var own_toy := view.get_node("Built/Lot%d/Toy" % own) as Node3D
				var other_x := view.camera.unproject_position(toy.global_position).x
				var own_x := view.camera.unproject_position(own_toy.global_position).x
				check(lot == own or absf(box.get_center().x - own_x) < absf(box.get_center().x - other_x),
					said + ": nearer lot %d than %d" % [own, lot])
				for part: String in ["Toy", "Reward0"]:
					var node := view.get_node("Built/Lot%d/%s" % [lot, part]) as Node3D
					check(not box.intersects(_on_screen(view, node)), "%s: %d over %d %s" % [said, own, lot, part])
				var card := view.signs.get_node("Card%d" % lot) as Control
				check(not box.intersects(card.get_global_rect()), "%s: %d over card %d" % [said, own, lot])
			for j in k:
				check(not box.intersects(seen[j].get_global_rect()), said + ": headlines apart")
