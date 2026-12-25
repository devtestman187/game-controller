## One player's trophy house as a node: settled it is one draw, with its newest floor apart three, it grows by a
## floor without building the older ones again, it is built piece by piece with nothing half built to see, and it
## rebuilds only when what it shows has changed. Heights are house_sizes' sums, worked out by hand.
extends "res://tests/case.gd"

const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Step := preload("res://scripts/town/town_step.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")

## The flag's knob over the toy's spot: the pole 1.7 and the knob 0.09.
const FLAG_OVER := 1.79
const NEAR := 0.01
## A generous limit for one step on a PC.
const STEP_MOST_MS := 100.0


func test_a_settled_house_is_one_mesh() -> void:
	var house := _built(_eight().slice(0, 4), false)
	eq(_seen(house).size(), 1, "visible meshes of a settled house")
	house.free()


func test_the_newest_floor_apart_makes_three_meshes_with_the_same_triangles() -> void:
	var apart := _built(_eight().slice(0, 4), true)
	var settled := _built(_eight().slice(0, 4), false)
	eq(_seen(apart).size(), 3, "visible meshes with the newest floor apart")
	eq(_triangles(apart), _triangles(settled), "triangles apart and settled")
	apart.free()
	settled.free()


func test_the_toy_and_the_flag_follow_the_height() -> void:
	# 1.19 foundation + 0.656 roof = 1.846, plus 0.656 a part; a floor is 2 parts and 1 a star.
	_stands_at([] as Array[HouseFloor], 1.846, "no floor")
	# 1 floor of 3 stars: 5 parts, 1.846 + 3.28.
	_stands_at(_eight().slice(0, 1), 5.126, "1 floor")
	# Stars 3, 2, 1, 3: parts 5 + 4 + 3 + 5 = 17, 1.846 + 11.152.
	_stands_at(_eight().slice(0, 4), 12.998, "4 floors")
	# Stars 3, 2, 1, 3, 2, 1, 3, 3: 16 + 18 = 34 parts, 1.846 + 22.304.
	_stands_at(_eight(), 24.15, "8 floors")


func test_adding_a_floor_gives_the_same_house_as_building_at_once() -> void:
	var floors := _eight()
	var grown := _built(floors.slice(0, 3), true)
	grown.add(floors[3])
	var direct := _built(floors.slice(0, 4), true)
	_same(grown, direct, "3 floors and one more")
	grown.free()
	direct.free()


func test_two_floors_queued_one_after_the_other() -> void:
	var floors := _eight()
	var grown := _built(floors.slice(0, 2), false)
	var queued := grown.add_steps(floors[2])
	queued.append_array(grown.add_steps(floors[3]))
	_run(queued)
	var direct := _built(floors.slice(0, 4), true)
	_same(grown, direct, "2 floors and two more")
	grown.free()
	direct.free()


func test_adding_a_floor_builds_no_older_one_again() -> void:
	var floors := _eight()
	var house := _built(floors.slice(0, 3), true)
	# Emptied, so that any older prize built again would show up in it (no public way to see what was computed).
	HousePrizes._raw.clear()
	HousePrizes._boxes.clear()
	var steps := house.add_steps(floors[3])
	eq(_kinds(steps, "floor") + _kinds(steps, "base") + _kinds(steps, "roof"), 1, "pieces to build for one floor more")
	_run(steps)
	eq(HousePrizes._raw.size(), 1, "prizes computed for one floor more")
	house.free()


func test_the_same_input_builds_nothing() -> void:
	var floors := _eight().slice(0, 3)
	var house := _built(floors, true)
	var body: Mesh = _part(house, "Body").mesh
	eq(house.steps(floors, PlayerLook.new(), 4, true).size(), 0, "steps for the same house")
	eq(body != null and _part(house, "Body").mesh == body, true, "the body's mesh is kept")
	eq(house.steps(floors, PlayerLook.new(), 8, true).size() > 0, true, "steps for another number of houses")
	eq(house.steps(floors, PlayerLook.new(1), 4, true).size() > 0, true, "steps for another look")
	house.free()


func test_another_color_set_changes_the_colors() -> void:
	var floors := _eight().slice(0, 2)
	var house := House.new()
	# Orange: its two sets are far enough apart that no other shade of the one is taken for the other.
	house.build(floors, PlayerLook.new(1), 4)
	# The foundation is the player's color darkened by 0.12.
	var first := PlayerColors.of_set(PlayerColors.EVERYONE, 1).darkened(0.12)
	var second := PlayerColors.of_set(PlayerColors.RED_GREEN, 1).darkened(0.12)
	eq([_painted(house, first), _painted(house, second)], [true, false], "set 0: first and second orange")
	PlayerColors.use(PlayerColors.RED_GREEN)
	house.build(floors, PlayerLook.new(1), 4)
	eq([_painted(house, first), _painted(house, second)], [false, true], "set 1: first and second orange")
	PlayerColors.use(PlayerColors.EVERYONE)
	house.free()


func test_steps_one_by_one_show_nothing_until_the_last() -> void:
	var floors := _eight()
	# Another hat than any other test's, so that this house's prizes are new to it.
	var house := House.new()
	var steps := house.steps(floors, PlayerLook.new(3), 8, true)
	eq(steps.size() >= 11, true, "steps for a base, a roof, 8 floors and the commit: %d" % steps.size())
	for i in steps.size():
		eq(steps[i].shows, i == steps.size() - 1, "step %d (%s) shows" % [i, steps[i].kind])
	for i in steps.size() - 1:
		steps[i].run.call()
		eq(_seen(house).size(), 0, "visible meshes after step %d (%s)" % [i, steps[i].kind])
	if not steps.is_empty():
		steps[-1].run.call()
	var direct := House.new()
	direct.build(floors, PlayerLook.new(3), 8, true)
	eq(_seen(house).size(), 3, "visible after the last step")
	_same(house, direct, "step by step")
	house.free()
	direct.free()


func test_the_writing_is_on_the_foundation() -> void:
	var house := _built(_eight().slice(0, 1), false)
	# Middle (0.12 stripe + 1.19 - 0.08 trim) / 2 high, at half the depth 3.0; 4.55 + 0.62 wide, 0.99 high.
	check(house.writing_middle().is_equal_approx(Vector3(0, 0.615, 1.5)), "middle %s" % house.writing_middle())
	check(house.writing_size().is_equal_approx(Vector2(5.17, 0.99)), "size %s" % house.writing_size())
	house.free()


func test_two_pale_floors_hover_over_the_house() -> void:
	var house := _built(_eight().slice(0, 2), false)
	house.show_pale(true)
	var seen := _seen(house)
	eq(seen.size(), 3, "house and two pale floors")
	if seen.size() == 3:
		var low := _part(house, "Pale0")
		var high := _part(house, "Pale1")
		eq(low.mesh == high.mesh, true, "one mesh for both")
		check(low.position.y > house.toy_spot().y + FLAG_OVER, "over the flag: %s" % low.position.y)
		# A pale floor is 3 parts high.
		check(high.position.y >= low.position.y + 1.968, "one over the other: %s" % high.position.y)
		var before := low.position.y
		house.add(_eight()[2])
		# A floor of 1 star is 3 parts.
		check(absf(low.position.y - before - 1.968) < NEAR, "up with the house: %s" % (low.position.y - before))
	house.show_pale(false)
	eq(_seen(house).size(), 3, "hidden again, the newest floor apart")
	house.free()


func test_no_step_takes_long_and_whole_houses_count_their_triangles() -> void:
	var floors := _eight()
	# Emptied, so that the first round computes every prize (no public way to forget them).
	HousePrizes._raw.clear()
	HousePrizes._boxes.clear()
	HouseCups._built.clear()
	HouseStatue._data.clear()
	for round_name: String in ["prizes not cached", "prizes cached"]:
		var house := House.new()
		var worst := 0.0
		var worst_kind := ""
		var steps := house.steps(floors, PlayerLook.new(), 4, true)
		for step in steps:
			var from := Time.get_ticks_usec()
			step.run.call()
			var ms := (Time.get_ticks_usec() - from) / 1000.0
			if ms > worst:
				worst = ms
				worst_kind = step.kind
		print("MEASURE %s: longest of %d steps %.1f ms (%s)" % [round_name, steps.size(), worst, worst_kind])
		check(worst > 0.0 and worst < STEP_MOST_MS, "%s: %.1f ms (%s)" % [round_name, worst, worst_kind])
		house.free()
	for count: int in [4, 8]:
		var whole := _built(floors.slice(0, count), false)
		print("MEASURE %d floors: %d triangles" % [count, _triangles(whole)])
		# Frame, base and roof alone are over 1000; a floor with its prize is at most a frame of 148 and two of 500.
		check(_triangles(whole) > 1000 and _triangles(whole) < 1270 + count * 1148, "%d floors" % count)
		whole.free()


# Rally's gold, silver and lone car, then statues; the seventh is golden.
func _eight() -> Array[HouseFloor]:
	return [HouseFloor.of("", 3), HouseFloor.of("", 2), HouseFloor.of("", 1), HouseFloor.of("castle", 3),
		HouseFloor.of("windmill", 2), HouseFloor.of("dragon", 1), HouseFloor.of("rocket", 3, true),
		HouseFloor.of("tree", 3)]


func _built(floors: Array[HouseFloor], apart: bool) -> House:
	var house := House.new()
	house.build(floors, PlayerLook.new(), 4, apart)
	return house


func _run(steps: Array[Step]) -> void:
	for step in steps:
		step.run.call()


func _kinds(steps: Array[Step], kind: String) -> int:
	var sum := 0
	for step in steps:
		sum += int(step.kind == kind)
	return sum


func _part(house: House, node_name: String) -> MeshInstance3D:
	return house.get_node(node_name) as MeshInstance3D


func _seen(house: House) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child in house.get_children():
		var part := child as MeshInstance3D
		if part != null and part.visible and part.mesh != null:
			out.append(part)
	return out


func _triangles(house: House) -> int:
	var sum := 0
	for part in _seen(house):
		var points: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		sum += points.size() / 3
	return sum


# Each visible part's name, corner count and bounds where it stands.
func _shape(house: House) -> Array[String]:
	var out: Array[String] = []
	for part in _seen(house):
		var points: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var box := part.transform * part.mesh.get_aabb()
		out.append("%s %d %s %s" % [part.name, points.size(), box.position.snappedf(NEAR), box.size.snappedf(NEAR)])
	return out


func _same(got: House, want: House, what: String) -> void:
	eq(_seen(want).size(), 3, what + ": parts to compare")
	eq(_shape(got), _shape(want), what)
	eq(got.toy_spot(), want.toy_spot(), what + ": toy")


func _stands_at(floors: Array[HouseFloor], high: float, what: String) -> void:
	var house := _built(floors, false)
	check(absf(house.toy_spot().y - high) < NEAR, "%s: toy at %s, want %s" % [what, house.toy_spot().y, high])
	var top := 0.0
	for part in _seen(house):
		top = maxf(top, (part.transform * part.mesh.get_aabb()).end.y)
	check(absf(top - high - FLAG_OVER) < NEAR, "%s: flag top %s, want %s" % [what, top, high + FLAG_OVER])
	house.free()


func _painted(house: House, color: Color) -> bool:
	for part in _seen(house):
		var colors: PackedColorArray = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for each in colors:
			if absf(each.r - color.r) + absf(each.g - color.g) + absf(each.b - color.b) < NEAR * 2.0:
				return true
	return false
