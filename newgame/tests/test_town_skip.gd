## A moment can be skipped or thrown out at any time and nothing is lost or left behind; `done` always comes; the
## crown does not jump at the cut; and round after round leaves the town no larger.
extends "res://tests/case.gd"

const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Moment := preload("res://scripts/town/town_moment.gd")
const Win := preload("res://scripts/town/town_moment_win.gd")
const State := preload("res://tests/town_state.gd")
const Step := preload("res://scripts/town/town_step.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")

const SCREEN := Vector2i(1280, 720)
const ROUNDS := 200
## The rounds repeat their lots after this many, so counts are compared one whole turn apart.
const TURN := 8


func _lot(seat: int, cups: int, points := 12) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = seat
	lot.name = "P%d" % seat
	lot.look = PlayerLook.of_seat(seat)
	lot.points = points
	for n in cups:
		lot.rewards.append(Reward.new(Message.REWARD_CUP))
	return lot


# The first has four older cups and a new one (one leaves), the second won for the first time (an empty stand).
func _lots() -> Array[ViewLot]:
	return [_lot(1, 5), _lot(2, 1)] as Array[ViewLot]


func _town(lots: Array[ViewLot]) -> View:
	var view := View.new()
	await mount(view, SCREEN)
	view.show_town(lots, 0.0, 0.0)
	return view


func _moment(view: View, lots: Array[ViewLot]) -> Moment:
	var wins: Array[Win] = [Win.new(0, 7), Win.new(1, 7)]
	return Moment.new(view, lots, wins, 0.0, 0.0)


# The moment is over: it says so, another pose writes nothing, and the town is `want`.
func _is_over(moment: Moment, view: View, want: Dictionary, said: String) -> void:
	check(moment.is_over(), said + ": the moment is over")
	moment.pose(2.0)
	eq(State.differences(State.of(view), want), [] as Array[String], said)


func test_skipped_before_and_between_any_steps_nothing_is_left() -> void:
	var lots := _lots()
	var want := State.of(await _town(lots))
	var view := await _town(lots)
	var count := _moment(view, lots).steps().size()
	check(count > 4, "steps to skip between: %d" % count)
	for done in count + 1:
		view = await _town(lots)
		var moment := _moment(view, lots)
		var steps := moment.steps()
		for i in done:
			steps[i].run.call()
		moment.finish()
		for i in range(done, count):
			steps[i].run.call()
		_is_over(moment, view, want, "skipped after %d steps" % done)
		unmount()


func test_skipped_during_play_and_twice_it_is_the_standing_town() -> void:
	var lots := _lots()
	var want := State.of(await _town(lots))
	for time: float in [0.0, 2.0, 4.0, 7.99, 8.0]:
		var view := await _town(lots)
		var moment := _moment(view, lots)
		for step in moment.steps():
			step.run.call()
		moment.pose(time)
		moment.finish()
		moment.finish()
		_is_over(moment, view, want, "at %.2f s, twice" % time)
		unmount()


# Every way the queue can lose the moment's steps, at each step they can be waiting at.
func test_steps_thrown_out_of_the_queue_end_the_moment() -> void:
	var lots := _lots()
	var changed := _lots()
	changed[1].look = PlayerLook.of_seat(5)
	var plain := State.of(await _town(lots))
	var other := State.of(await _town(changed))
	var count := _moment(await _town(lots), lots).steps().size()
	for way: String in ["prepare", "changed prepare", "show_town", "cancel"]:
		for done in count:
			var view := await _town(lots)
			var moment := _moment(view, lots)
			view.ahead.build(moment.steps())
			State.run(view, done)
			match way:
				"prepare":
					view.prepare(lots, 0.0, 0.0)
				"changed prepare":
					view.prepare(changed, 0.0, 0.0)
				"show_town":
					view.show_town(changed, 0.0, 0.0)
				"cancel":
					view.ahead.cancel()
			State.run(view)
			var want := other if way in ["changed prepare", "show_town"] else plain
			_is_over(moment, view, want, "%s after %d steps" % [way, done])
			unmount()


func test_queued_behind_the_towns_steps_a_prepare_ends_the_moment() -> void:
	var lots := _lots()
	var want := State.of(await _town(lots))
	var view := View.new()
	await mount(view, SCREEN)
	var moment := _moment(view, lots)
	var queue := view.steps(lots, 0.0, 0.0)
	queue.append_array(moment.steps())
	view.ahead.build(queue)
	State.run(view, queue.size() - 2)
	view.prepare(lots, 0.0, 0.0)
	State.run(view)
	_is_over(moment, view, want, "prepared again")


func test_a_moment_that_ran_from_the_queue_plays() -> void:
	var lots := _lots()
	var view := await _town(lots)
	var moment := _moment(view, lots)
	view.ahead.build(moment.steps())
	State.run(view)
	check(not moment.is_over(), "not over")
	moment.pose(4.0)
	# The points count from 7 to 12 between 3.2 s and 5.2 s.
	var points := (view.signs.get_node("Card0/Points") as Label).text.to_int()
	check(points > 7 and points < 12, "it plays: %d points" % points)


func _counted(view: View) -> Array[int]:
	var said: Array[int] = []
	view.ahead.done.connect(func() -> void: said.append(1))
	return said


func test_cancel_says_done_once_and_only_when_something_waited() -> void:
	var view := await _town(_lots())
	var said := _counted(view)
	view.ahead.cancel()
	eq(said.size(), 0, "nothing waited")
	view.ahead.build([Step.new("x", func() -> void: pass)] as Array[Step])
	view.ahead.cancel()
	eq(said.size(), 1, "a waiting list")
	view.ahead.cancel()
	await settle()
	eq(said.size(), 1, "and no more")


func _wait_for_done(view: View, woke: Array[bool]) -> void:
	await view.ahead.done
	woke.append(view.has_node("Built/Lot1/Toy"))


func test_who_waits_for_done_wakes_when_show_town_takes_over_and_finds_the_town() -> void:
	var view := View.new()
	await mount(view, SCREEN)
	var said := _counted(view)
	var woke: Array[bool] = []
	view.prepare(_lots(), 0.0, 0.0)
	_wait_for_done(view, woke)
	State.run(view, 3)
	view.show_town(_lots(), 0.0, 0.0)
	eq(woke, [true] as Array[bool], "woken, with the town standing")
	await settle()
	eq(said.size(), 1, "done once")


func _worn(view: View, count: int) -> String:
	var out := ""
	for i in count:
		out += "c" if (view.get_node("Built/Lot%d/Toy/Crown" % i) as Node3D).visible else "-"
	return out


# Each case: the points of the winner (lot 0, from 7) and of two others, who leads by the data, and the crowns.
func test_at_the_cut_the_crowns_are_on_the_same_toys() -> void:
	for case: Array in [
			["the leader did not win", [12, 20, 3], [false, true, false], "-c-"],
			["the winner draws level", [12, 12, 3], [true, true, false], "cc-"],
			["the winner passes", [12, 10, 10], [true, false, false], "c--"],
			["two level over the winner", [12, 15, 15], [false, true, true], "-cc"]]:
		var lots: Array[ViewLot] = []
		for i in 3:
			lots.append(_lot(i + 1, 1, case[1][i]))
			lots[i].leads = case[2][i]
		var view := await _town(lots)
		var wins: Array[Win] = [Win.new(0, 7)]
		var moment := Moment.new(view, lots, wins, 0.0, 0.0)
		for step in moment.steps():
			step.run.call()
		moment.pose(7.99)
		eq(_worn(view, 3), case[3], str(case[0]) + " at 7.99 s")
		moment.pose(8.0)
		eq(_worn(view, 3), case[3], str(case[0]) + " at 8 s")
		unmount()


# Nodes under the view, and the different meshes and materials they draw with.
func _count(node: Node, meshes: Dictionary, materials: Dictionary) -> int:
	var sum := 1
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		meshes[mesh] = true
		for i in mesh.get_surface_count():
			materials[mesh.surface_get_material(i)] = true
	if node is GeometryInstance3D:
		materials[(node as GeometryInstance3D).material_override] = true
	for child in node.get_children():
		sum += _count(child, meshes, materials)
	return sum


func _counts(view: View) -> Array:
	var meshes := {}
	var materials := {}
	var nodes := _count(view, meshes, materials)
	return [nodes, meshes.size(), materials.size()]


func test_200_rounds_leave_the_town_no_larger() -> void:
	var view := await _town(_lots())
	var at: Dictionary[int, Array] = {}
	var objects: Dictionary[int, float] = {}
	for round_nr in ROUNDS:
		var lots := _lots()
		# Another look, a third lot and a champion now and then.
		lots[1].look = PlayerLook.of_seat(2 + round_nr % 2)
		if round_nr % 4 >= 2:
			lots.append(_lot(3, 2))
		lots[0].champion = round_nr % TURN >= 4
		view.prepare(lots, 0.0, 0.0)
		State.run(view)
		var moment := _moment(view, lots)
		view.ahead.build(moment.steps())
		# Every other round is skipped half way through its steps.
		State.run(view, 3 if round_nr % 2 == 1 else -1)
		moment.pose(4.0)
		moment.finish()
		State.run(view)
		if round_nr % TURN == TURN - 1:
			await tree.process_frame
			at[round_nr] = _counts(view)
			objects[round_nr] = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var early := 2 * TURN - 1
	eq(at[ROUNDS - 1], at[early], "nodes, meshes, materials under the view")
	eq(objects[ROUNDS - 1], objects[early], "nodes alive")
