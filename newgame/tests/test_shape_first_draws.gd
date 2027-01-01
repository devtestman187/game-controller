## The choice page is drawn alone before the warm-up joins it, one node a frame, and the first draws' lines in the log.
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const DrawLog := preload("res://scripts/shape/shape_draw_log.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Celebration := preload("res://scripts/shape/shape_celebration.gd")

const NAMES: Array[String] = ["WarmUp", "FireworksWarmUp", "GlowWarmUp", "MarksWarmUp", "HeadWarmUp",
	"RingWarmUp", "WrongWarmUp"]


## The lines the game prints.
class Printed extends Logger:
	var lines: Array[String] = []

	func _log_message(message: String, error: bool) -> void:
		if not error:
			lines.append(message.strip_edges())


func _frames(count: int) -> void:
	for i in count:
		await tree.process_frame


func _opened() -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	await mount(scene, Vector2i(956, 440))
	scene.set_process(false)
	await _frames(8)
	return scene


func _in_tree(scene: Scene) -> int:
	return scene.find_children("*WarmUp*", "Node3D", true, false).size()


## Called right as the choice page is opened: after i frames are drawn, i - 2 nodes are there, from none to all seven.
func _one_more_each_frame(scene: Scene, what: String) -> void:
	eq(_in_tree(scene), 0, what + ": as it opens")
	var want: Array[int] = [0, 0, 1, 2, 3, 4, 5, 6, 7, 7]
	for i in want.size():
		await _frames(1)
		eq(_in_tree(scene), want[i], "%s: after frame %d" % [what, i + 1])
		eq(scene.celebration.warm.size(), want[i], "%s: listed after frame %d" % [what, i + 1])
	eq(scene.celebration.warm.map(func(node: Node3D) -> String: return node.name), NAMES, what + ": all")


func test_a_new_scene_draws_its_choice_page_twice_alone() -> void:
	await _frames(1)
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	mount(scene, Vector2i(956, 440))
	await _one_more_each_frame(scene, "new scene")
	await settle()


func test_a_second_visit_from_the_count_does_the_same() -> void:
	var scene := await _opened()
	scene.pick("windmill")
	await _frames(1)
	scene.go_back()
	await _one_more_each_frame(scene, "back from the count")


func test_a_visit_from_the_settings_does_the_same() -> void:
	var scene := await _opened()
	scene.choice.tune.pressed.emit()
	await _frames(1)
	scene.go_back()
	await _one_more_each_frame(scene, "back from settings")


func test_a_pick_on_the_first_frame_starts_at_once_with_all_seven() -> void:
	var scene := await _opened()
	scene.choose()
	await _frames(1)
	eq(_in_tree(scene), 0, "none yet")
	scene.pick("windmill")
	eq(scene.flow.screen, Flow.Screen.COUNT, "the count at once")
	eq(scene.celebration.warm.map(func(node: Node3D) -> String: return node.name), NAMES, "all in the count")
	eq(_in_tree(scene), 7, "all in the tree")
	await _frames(3)
	eq(_in_tree(scene), 7, "and no more")


func test_a_pick_between_two_nodes_adds_the_rest_once() -> void:
	var scene := await _opened()
	scene.choose()
	await _frames(4)
	eq(_in_tree(scene), 2, "two so far")
	scene.pick("windmill")
	eq(scene.celebration.warm.map(func(node: Node3D) -> String: return node.name), NAMES, "each once")
	eq(_in_tree(scene), 7, "seven in the tree")


## The choice page lays them under the middle of the whole board; the round shows only its own part of it.
func test_the_count_lays_them_under_the_rounds_own_board() -> void:
	var scene := await _opened()
	scene.celebration.warm[0].position += Vector3(30, 0, 30)
	scene.pick("windmill")
	var want := View.world_at(scene.celebration._warm_at, -Celebration.WARM_DEPTH)
	for node: Node3D in scene.celebration.warm:
		check(node.position.is_equal_approx(want), "%s: got %s, want %s" % [node.name, node.position, want])


func test_leaving_between_two_nodes_frees_the_waiting_ones_too() -> void:
	var scene := await _opened()
	scene.choose()
	await _frames(3)
	eq(_in_tree(scene), 1, "one so far")
	var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	scene.choice.tune.pressed.emit()
	await _frames(3)
	eq(_in_tree(scene), 0, "none in the tree")
	eq(scene.celebration.warm.size(), 0, "none listed")
	# Six were waiting outside the tree, one of them with a child.
	eq(before - Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), 7.0, "the waiting ones are gone")


## The words of each line that begins with SHAPE-DRAW, without the time.
func _said(printed: Printed) -> Array[String]:
	var out: Array[String] = []
	for line: String in printed.lines:
		if line.begins_with("SHAPE-DRAW "):
			var shape := RegEx.create_from_string("^SHAPE-DRAW first=(\\w+) ms=\\d+$").search(line)
			check(shape != null, "the line's form: " + line)
			if shape != null:
				out.append(shape.get_string(1))
	out.sort()
	return out


func test_each_line_comes_once_an_app_start() -> void:
	DrawLog.said.clear()
	var printed := Printed.new()
	OS.add_logger(printed)
	var scene := await _opened()
	for visit in 2:
		scene.pick("windmill")
		await _frames(3)
		scene.go_back()
		await _frames(8)
	var next := await _opened()
	next.pick("windmill")
	await _frames(3)
	OS.remove_logger(printed)
	var want: Array[String] = ["FireworksWarmUp", "GlowWarmUp", "HeadWarmUp", "MarksWarmUp", "RingWarmUp", "WarmUp", "WrongWarmUp",
		"choice", "count"]
	eq(_said(printed), want, "the lines")


func test_a_line_has_the_time_of_its_frame() -> void:
	DrawLog.said.clear()
	var now: Array[int] = [1000000]
	var draws := DrawLog.new(func() -> int: return now[0])
	var printed := Printed.new()
	OS.add_logger(printed)
	await _frames(1)
	draws.mark("choice")
	draws.tick()
	eq(printed.lines.size(), 0, "not before the frame is over")
	await _frames(1)
	# 1250000 - 1000000 us = 250 ms.
	now[0] = 1250000
	draws.tick()
	draws.tick()
	OS.remove_logger(printed)
	eq(printed.lines, ["SHAPE-DRAW first=choice ms=250"] as Array[String], "one line")
