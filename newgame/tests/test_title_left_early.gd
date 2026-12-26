## What the title leaves behind: nothing, wherever in its building it is left, and nothing more after ten rounds
## between the title and the lobby with the real street and town.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Gate := preload("res://scripts/party/screens/title_gate.gd")
const World := preload("res://scripts/title/title_world.gd")

const SAFE := Rect2(62, 0, 832, 419)
const ROUNDS := 10
## The second half shows the same toys and prizes as the first: what is kept for them is made by then.
const HALF := 5
## Far more pictures than a town or a street takes.
const MOST_PICTURES := 900

var page: Page


func unmount() -> void:
	page = null
	super()


func test_a_street_left_at_any_step_leaves_no_node_behind() -> void:
	var before := _orphans()
	var first := World.new()
	tree.root.add_child(first)
	var count := first.steps().size()
	first.free()
	var left_at := PackedInt32Array()
	for stop in count + 1:
		var was := _orphans()
		var world := World.new()
		tree.root.add_child(world)
		var steps := world.steps()
		# What is kept from one street to the next can spare a later one a step.
		for i in mini(stop, steps.size()):
			steps[i].run.call()
		steps.clear()
		world.free()
		if _orphans() > was:
			left_at.append(stop)
	eq(left_at, PackedInt32Array(), "steps after which leaving orphans a node")
	eq(_orphans(), before, "orphans")


func test_ten_rounds_between_title_and_lobby_leave_nothing_more() -> void:
	Gate.default_world = func() -> World: return World.new()
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = Page.Kind.BIG
	page.safe = SAFE
	await mount(page, Vector2i(956, 440))
	await _until(_street_stands, "the first street")
	var warm := {}
	for i in ROUNDS:
		(page.title_world as World).turn = i % HALF * 2
		page.title.main.pressed.emit()
		await _until(func() -> bool: return page.title_world == null, "the lobby's town")
		page.go_back()
		# Every other time the title is left again while its street is still being built.
		if i % HALF % 2 == 1:
			await _pictures(3)
			page.title.main.pressed.emit()
			await _until(func() -> bool: return page.title_world == null, "the town again")
			page.go_back()
		await _until(_street_stands, "the street of round %d" % i)
		await _pictures(3)
		if i == HALF - 1:
			warm = _counts()
	var now := _counts()
	for what: String in now:
		check(now[what] <= warm[what], "%s: %d after %d rounds, %d after %d" % [what, warm[what], HALF,
				now[what], ROUNDS])


func _street_stands() -> bool:
	var world := page.title_world as World
	return world != null and world.is_built()


## Resources count textures and meshes too. Plain objects are left out: the prizes kept for each turn add some until all
## have been shown, which takes over 20 rounds; from there on they stand still (measured by hand).
func _counts() -> Dictionary[String, int]:
	return {
		"orphans": _orphans(),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
	}


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _pictures(count: int) -> void:
	for i in count:
		await tree.process_frame


func _until(done: Callable, what: String) -> void:
	for i in MOST_PICTURES:
		if done.call():
			return
		await tree.process_frame
	check(false, "never came: " + what)
