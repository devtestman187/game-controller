## The moment after a game: everything follows from the time, nothing teleports, and it ends (or is cut short) as
## the town that would stand without it.
extends "res://tests/case.gd"

const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Moment := preload("res://scripts/town/town_moment.gd")
const Win := preload("res://scripts/town/town_moment_win.gd")
const Layout := preload("res://scripts/town/town_layout.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")

const SCREEN := Vector2i(1280, 720)
const TOTAL_S := 8.0
const PICTURES := 480
## The camera is at most about 40 units from the row and the glide crosses at most 25 of them in 1.4 s (84 pictures);
## the steepest step of an ease in and out is 1.5 times the mean: 25 * 1.5 / 84.
const CAMERA_STEP := 0.45
## Newest spot to the front row is at most 5.6 units in 0.8 s (48 pictures): 1.5 * 5.6 / 48 = 0.175, and a hop of 0.6
## units adds at most 3.15 * 0.6 / 48 = 0.04.
const SHIFT_STEP := 0.22
## A drop of 3 units in the first 0.6 s of 1 s, falling ever faster: its last step is 2 * 3 / 0.6 / 60.
const DROP_STEP := 0.18
## The cheer's hop is 0.35 units up and down four times in 2.6 s: 3.15 * 0.35 / 0.65 / 60.
const TOY_STEP := 0.05
## An arm turns at most about 100 degrees (1.75) in 0.35 s (21 pictures), eased: 1.5 * 1.75 / 21.
const ARM_STEP := 0.15
## Node sizes are 0.1 at most (rewards) and grow or shrink over 0.2 s or more: 1.5 * 0.1 / 12.
const SIZE_STEP := 0.013
## A thing comes and goes only when it is this small.
const GONE_SIZE := 0.002
const MOST_TRIANGLES := 53000
const NAMES: Array[String] = ["Ada", "Ben", "Cy", "Dot", "Eve", "Fay", "Gus", "Hal"]

var _faces: Dictionary[Mesh, int] = {}


func _lot(seat: int, kinds: Array) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = seat
	lot.name = NAMES[seat - 1]
	lot.look = PlayerLook.of_seat(seat)
	lot.points = 12
	lot.cheers = true
	for kind: String in kinds:
		lot.rewards.append(Reward.new(kind, "windmill" if kind == Message.REWARD_STATUE else ""))
	return lot


# `count` lots with `held` cups each; lot 0 also won `won` just now.
func _lots(count: int, held: int, won: String) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in count:
		var kinds: Array = []
		for n in held:
			kinds.append(Message.REWARD_CUP)
		if i == 0:
			kinds.append(won)
		out.append(_lot(i + 1, kinds))
	return out


func _town(lots: Array[ViewLot]) -> View:
	var view := View.new()
	await mount(view, SCREEN)
	view.show_town(lots, 0.0, 0.0)
	return view


func _moment(view: View, lots: Array[ViewLot], winners: Array[int]) -> Moment:
	var wins: Array[Win] = []
	for i in winners:
		wins.append(Win.new(i, 7))
	var moment := Moment.new(view, lots, wins, 0.0, 0.0)
	for step in moment.steps():
		step.run.call()
	return moment


# Every toy, reward and arm, by its path: where it stands and whether it is seen.
func _things(view: View) -> Dictionary:
	var out := {}
	for holder in view.get_node("Built").get_children():
		if not holder.name.begins_with("Lot"):
			continue
		for node: Node3D in holder.get_children():
			out["%s/%s" % [holder.name, node.name]] = [node.transform, node.visible]
			if node.name == "Toy":
				for arm: String in ["ArmLeft", "ArmRight"]:
					out["%s/Toy/%s" % [holder.name, arm]] = [(node.get_node(arm) as Node3D).transform, true]
	return out


func _words(view: View) -> Dictionary:
	var out := {}
	for sign: Control in view.signs.get_children():
		if not sign.visible:
			continue
		var text := ""
		for label in sign.find_children("*", "Label", true, false):
			text += (label as Label).text + " "
		out[String(sign.name)] = [sign.position, text]
	return out


# What is seen: camera, things and signs.
func _seen(view: View) -> Dictionary:
	var out := {"camera": view.camera.transform, "signs": _words(view)}
	var things := _things(view)
	for path: String in things:
		if things[path][1]:
			out[path] = things[path][0]
	return out


func _same(got: Dictionary, want: Dictionary, said: String) -> void:
	eq(got.keys().size(), want.keys().size(), said + ": the same things " + str(got.keys()))
	for key: String in want:
		if not got.has(key):
			check(false, "%s: %s is missing" % [said, key])
		elif key == "signs":
			eq(got[key], want[key], said + ": signs")
		else:
			var a: Transform3D = got[key]
			var b: Transform3D = want[key]
			check(a.is_equal_approx(b), "%s: %s got %s want %s" % [said, key, a, b])


func _points(view: View, lot: int) -> int:
	return int((view.signs.get_node("Card%d/Points" % lot) as Label).text)


func _visible_triangles(node: Node) -> int:
	if node is Node3D and not (node as Node3D).visible:
		return 0
	var sum := 0
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		if not _faces.has(mesh):
			_faces[mesh] = mesh.get_faces().size() / 3
		sum = _faces[mesh]
	if node is MultiMeshInstance3D:
		var many := (node as MultiMeshInstance3D).multimesh
		var shown := many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count
		sum = many.mesh.get_faces().size() / 3 * shown
	for child in node.get_children():
		sum += _visible_triangles(child)
	return sum


func test_the_spans_are_the_jobs_and_add_to_eight_seconds() -> void:
	eq([Moment.GLIDE_S, Moment.DROP_S, Moment.CHEER_S, Moment.BACK_S], [1.4, 1.0, 2.6, 1.4], "the job's spans")
	check(is_equal_approx(Moment.TOTAL_S, TOTAL_S), "8 s, got %f" % Moment.TOTAL_S)


func test_nothing_moves_more_than_a_step_from_one_picture_to_the_next() -> void:
	# A cup on a lot with four (one leaves), a car on a lot with none, a statue on a lot with one.
	for case: Array in [[4, 4, Message.REWARD_CUP], [4, 0, Message.REWARD_CAR], [2, 1, Message.REWARD_STATUE]]:
		var lots := _lots(case[0], case[1], case[2])
		var view: View = await _town(lots)
		var moment := _moment(view, lots, [0])
		var said := str(case)
		moment.pose(0.0)
		var eye := view.camera.position
		var was := _things(view)
		var points := _points(view, 0)
		var worst: Array[String] = []
		var travel := 0.0
		eq(points, 7, said + ": starts at the old points")
		for n in range(1, PICTURES + 1):
			var time := n / 60.0
			moment.pose(time)
			if view.camera.position.distance_to(eye) > CAMERA_STEP:
				worst.append("camera %f at %f" % [view.camera.position.distance_to(eye), time])
			travel += view.camera.position.distance_to(eye)
			eye = view.camera.position
			var now := _things(view)
			for path: String in now:
				_check_step(path, was[path], now[path], worst)
			was = now
			check(_points(view, 0) >= points, said + ": points only rise")
			points = _points(view, 0)
		eq(worst.slice(0, 3), [], said)
		eq(points, 12, said + ": ends at the new points")
		check(travel > 5.0, said + ": the camera glides there and back, went %f" % travel)


func _check_step(path: String, was: Array, now: Array, worst: Array[String]) -> void:
	var a: Transform3D = was[0]
	var b: Transform3D = now[0]
	if path.contains("/Arm"):
		var turn := a.basis.get_rotation_quaternion().angle_to(b.basis.get_rotation_quaternion())
		if turn > ARM_STEP:
			worst.append("%s turns %f" % [path, turn])
		return
	var limit := SHIFT_STEP
	if path.ends_with("/Toy"):
		limit = TOY_STEP
	elif path.ends_with("/Reward0"):
		limit = DROP_STEP
	if was[1] != now[1]:
		var size := (b if now[1] else a).basis.get_scale().x
		if size > GONE_SIZE:
			worst.append("%s comes or goes at size %f" % [path, size])
	if was[1] and now[1]:
		if a.origin.distance_to(b.origin) > limit:
			worst.append("%s moves %f" % [path, a.origin.distance_to(b.origin)])
		if absf(a.basis.get_scale().x - b.basis.get_scale().x) > SIZE_STEP:
			worst.append("%s grows %f" % [path, b.basis.get_scale().x - a.basis.get_scale().x])


func test_each_phase_stands_as_told_at_its_sample_time() -> void:
	var lots := _lots(4, 4, Message.REWARD_CUP)
	var view: View = await _town(lots)
	var whole := view.camera.transform
	var moment := _moment(view, lots, [0])
	var layout := Layout.new(4)
	var close := layout.camera(Vector2(SCREEN), 0.0, 0.0, [0])
	var newest := view.get_node("Built/Lot0/Reward0") as Node3D
	var front := view.get_node("Built/Lot0/Reward1") as Node3D
	var arm := view.get_node("Built/Lot0/Toy/ArmLeft") as Node3D
	var leaving := view.get_node_or_null("Built/Lot0/Leaving") as Node3D
	check(leaving != null, "the fourth older reward stands, to go into +1")
	if leaving == null:
		return
	moment.pose(0.0)
	check(view.camera.transform.is_equal_approx(whole), "0 s: the whole town")
	check(not newest.visible and leaving.visible, "0 s: the new one is not there yet, four older are")
	check(front.position.distance_to(layout.lots[0].newest) < 0.01, "0 s: the last one still stands as newest")
	eq(_points(view, 0), 7, "0 s: the old points")
	eq(view.signs.get_node_or_null("More0") != null and (view.signs.get_node("More0") as Control).visible, false,
		"0 s: no +1 yet")
	var down := arm.basis
	moment.pose(1.4)
	check(view.camera.transform.is_equal_approx(close), "1.4 s: at the winner's lot")
	moment.pose(2.2)
	check(front.position.distance_to(layout.lots[0].older[0]) < 0.01, "2.2 s: it moved to the front row")
	check(not leaving.visible, "2.2 s: the fourth older one is gone")
	check((view.signs.get_node("More0") as Control).visible, "2.2 s: +1")
	check(not newest.visible, "2.2 s: the new one not yet")
	_check_from_the_landing(view, moment, down)


# The rest of the phases, from the moment the new reward has landed; `down` is how a hanging arm is turned.
func _check_from_the_landing(view: View, moment: Moment, down: Basis) -> void:
	var whole := Layout.new(4).camera(Vector2(SCREEN), 0.0, 0.0)
	var close := Layout.new(4).camera(Vector2(SCREEN), 0.0, 0.0, [0])
	var layout := Layout.new(4)
	var newest := view.get_node("Built/Lot0/Reward0") as Node3D
	var arm := view.get_node("Built/Lot0/Toy/ArmLeft") as Node3D
	moment.pose(3.2)
	check(newest.visible and newest.position.distance_to(layout.lots[0].newest) < 0.01, "3.2 s: it has landed")
	eq(_points(view, 0), 7, "3.2 s: points count from here")
	moment.pose(4.5)
	check(_points(view, 0) > 7 and _points(view, 0) < 12, "4.5 s: counting, got %d" % _points(view, 0))
	check(arm.basis.get_rotation_quaternion().angle_to(down.get_rotation_quaternion()) > 1.0, "4.5 s: arms up")
	moment.pose(5.8)
	eq(_points(view, 0), 12, "5.8 s: all counted")
	moment.pose(6.6)
	check(view.camera.transform.is_equal_approx(close), "6.6 s: the hold ends at the lot")
	moment.pose(8.0)
	check(view.camera.transform.is_equal_approx(whole), "8 s: the whole town again")
	moment.pose(4.5)
	var there := _seen(view)
	moment.pose(0.5)
	moment.pose(4.5)
	_same(_seen(view), there, "4.5 s after another time")


func test_two_winners_are_both_in_view_at_the_middle() -> void:
	var lots := _lots(4, 1, Message.REWARD_CUP)
	lots[2].rewards.append(Reward.new(Message.REWARD_CAR))
	var view: View = await _town(lots)
	var moment := _moment(view, lots, [0, 2])
	var close := Layout.new(4).camera(Vector2(SCREEN), 0.0, 0.0, [0, 2])
	moment.pose(4.0)
	check(view.camera.transform.is_equal_approx(close), "the camera of their lots together")
	for lot: int in [0, 2]:
		for part: String in ["Toy", "Reward0"]:
			var node := view.get_node("Built/Lot%d/%s" % [lot, part]) as Node3D
			var at := view.camera.unproject_position(node.position)
			check(node.visible and Rect2(Vector2.ZERO, SCREEN).has_point(at), "lot %d %s at %s" % [lot, part, at])
		check(_points(view, lot) > 7, "lot %d counts" % lot)


func test_cut_short_at_any_time_it_stands_as_without_a_moment() -> void:
	for case: Array in [[4, 4, Message.REWARD_CUP], [4, 0, Message.REWARD_CAR], [2, 1, Message.REWARD_STATUE]]:
		var lots := _lots(case[0], case[1], case[2])
		var plain: View = await _town(lots)
		var want := _seen(plain)
		var names := _things(plain).keys()
		for time: float in [0.0, 1.0, 1.8, 2.7, 4.4, 7.0, 8.0]:
			var view: View = await _town(lots)
			var moment := _moment(view, lots, [0])
			moment.pose(time)
			if time < TOTAL_S:
				check(_seen(view).hash() != want.hash(), "%s at %f: the moment is on its way" % [case, time])
			moment.finish()
			moment.pose(2.0)
			_same(_seen(view), want, "%s cut at %f" % [case, time])
			eq(_things(view).keys(), names, "nothing of the moment is left")
			eq((view.get_node("Built/Lot0/Reward1/Mesh") as MeshInstance3D).mesh.get_faces().size() if case[1] > 0 else 0,
				(plain.get_node("Built/Lot0/Reward1/Mesh") as MeshInstance3D).mesh.get_faces().size() if case[1] > 0 else 0,
				"the older one's own mesh")
			view.queue_free()


## The town's queue may still hold the steps of a moment its page has ended and let go.
func test_the_steps_of_a_moment_nobody_holds_any_more_do_nothing() -> void:
	var lots := _lots(2, 1, Message.REWARD_CUP)
	var view: View = await _town(lots)
	var moment: Moment = Moment.new(view, lots, [Win.new(0, 7)] as Array[Win], 0.0, 0.0)
	var steps := moment.steps()
	var want := _seen(view)
	moment.finish()
	moment = null
	var ran := 0
	for step in steps:
		check(step.run.is_valid(), "step %d can still be called" % ran)
		if step.run.is_valid():
			step.run.call()
		ran += 1
	check(ran > 1, "steps looked at: %d" % ran)
	_same(_seen(view), want, "nothing moved")


func test_at_eight_seconds_it_is_the_standing_town() -> void:
	var lots := _lots(4, 4, Message.REWARD_CUP)
	var plain: View = await _town(lots)
	var view: View = await _town(lots)
	var moment := _moment(view, lots, [0])
	moment.pose(0.0)
	check(_seen(view).hash() != _seen(plain).hash(), "0 s: not yet the town after the game")
	moment.pose(8.0)
	_same(_seen(view), _seen(plain), "8 s")


func test_the_town_stays_within_the_triangle_limit_in_every_picture() -> void:
	var lots := _lots(4, 4, Message.REWARD_CUP)
	for i in range(1, 4):
		lots[i].rewards.append(Reward.new(Message.REWARD_CUP))
	var view: View = await _town(lots)
	var moment := _moment(view, lots, [0, 1, 2, 3])
	var most := 0
	for n in range(0, PICTURES + 1, 6):
		moment.pose(n / 60.0)
		most = maxi(most, _visible_triangles(view))
	print("town triangles in the moment, 4 winners: %d" % most)
	check(most > 10000 and most <= MOST_TRIANGLES, "%d of at most %d" % [most, MOST_TRIANGLES])
