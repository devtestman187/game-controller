## The end of the party while it changes: a champion who leaves, the way back to the town, a second prepare, every
## number of lots and the squarest screen. A changed town must be the same, node for node, as one built fresh.
extends "res://tests/case.gd"

const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const End := preload("res://tests/test_town_end.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")

const SCREEN := Vector2i(1280, 800)
## The squarest screen a tablet has: 4 to 3.
const SQUARE_SCREEN := Vector2i(1024, 768)
## Positions and sizes that agree this closely are the same place.
const SAME := 0.001

## The other test file's lots and measures, without its tests.
var _end: End


func _helper() -> End:
	if _end == null:
		_end = End.new()
		_end.tree = tree
	return _end


# Four lots, the named ones champions, each with more rewards than a shelf shows, so that there are "+2" signs too.
func _rich(champions: Array) -> Array[ViewLot]:
	var out := _helper()._lots(4, champions)
	for lot in out:
		for n in 4:
			lot.rewards.append(Reward.new(Message.REWARD_CUP))
	return out


func _below(size: Vector2i) -> float:
	return _helper()._below(size)


func _blank(size := SCREEN) -> View:
	var view := View.new()
	await mount(view, size)
	return view


func _show(view: View, lots: Array[ViewLot]) -> void:
	view.show_town(lots, 0.0, _below(SCREEN))


static func _place(at: Transform3D) -> String:
	var step := Vector3.ONE * SAME
	return str([at.origin.snapped(step), at.basis.x.snapped(step), at.basis.y.snapped(step), at.basis.z.snapped(step)])


# One line for every node that is seen: what it is, where it is and what it shows.
func _seen(node: Node, path: String, out: PackedStringArray) -> void:
	if (node is Node3D and not (node as Node3D).visible) or (node is CanvasItem and not (node as CanvasItem).visible):
		return
	var line := path
	if node is Node3D:
		line += " at " + _place((node as Node3D).global_transform)
	if node is MeshInstance3D:
		line += " mesh %d" % (node as MeshInstance3D).mesh.surface_get_arrays(0).hash()
	if node is MultiMeshInstance3D:
		var many := (node as MultiMeshInstance3D).multimesh
		for i in many.visible_instance_count:
			line += " " + _place(many.get_instance_transform(i))
	if node is Control:
		line += " box %s" % (node as Control).get_global_rect()
	if node is Label:
		line += " says %s" % (node as Label).text
	if node.has_meta("words"):
		line += " words %s" % [node.get_meta("words")]
	out.append(line)
	for child in node.get_children():
		var called := String(child.name)
		if called != "Ahead":
			_seen(child, path + "/" + (child.get_class() if called.begins_with("@") else called), out)


func _same_as_fresh(view: View, lots: Array[ViewLot], said: String) -> void:
	var fresh := View.new()
	# Beside the first, in a screen of the same size.
	view.get_parent().add_child(fresh)
	_show(fresh, lots)
	var got := PackedStringArray()
	var want := PackedStringArray()
	_seen(view, "View", got)
	_seen(fresh, "View", want)
	view.camera.make_current()
	fresh.get_parent().remove_child(fresh)
	fresh.free()
	got.sort()
	want.sort()
	var differ: Array[String] = []
	for line in got:
		if not want.has(line):
			differ.append("has " + line.left(120))
	for line in want:
		if not got.has(line):
			differ.append("lacks " + line.left(120))
	check(differ.is_empty() and got.size() == want.size(), "%s: %d lines, fresh %d: %s" % [said, got.size(),
		want.size(), differ.slice(0, 4)])


func test_a_champion_who_leaves_during_the_end_leaves_the_town_as_if_built_without_them() -> void:
	var view := await _blank()
	_show(view, _rich([0, 2]))
	var lots := _rich([0, 2])
	lots[2].free = true
	_show(view, lots)
	eq(_helper()._standing(view), [0], "one champion stays")
	_same_as_fresh(view, lots, "champion's lot free")
	var away := _rich([0, 2])
	away[0].here = false
	_show(view, away)
	_same_as_fresh(view, away, "champion away")


func test_after_the_end_the_town_is_node_for_node_as_a_fresh_one() -> void:
	var view := await _blank()
	_show(view, _rich([]))
	for champions: Array in [[1], [0, 3], [0, 1, 2, 3]]:
		_show(view, _rich(champions))
		_same_as_fresh(view, _rich(champions), "end with %s" % [champions])
		view.prepare(_rich([]), 0.0, _below(SCREEN))
		await view.ahead.done
		_same_as_fresh(view, _rich([]), "back from %s" % [champions])


func test_preparing_the_end_twice_builds_it_once() -> void:
	var view := await _blank()
	_show(view, _rich([]))
	view.prepare(_rich([0, 3]), 0.0, _below(SCREEN))
	await tree.process_frame
	await tree.process_frame
	# The second list starts over a half-built one.
	view.prepare(_rich([0, 3]), 0.0, _below(SCREEN))
	await view.ahead.done
	_same_as_fresh(view, _rich([0, 3]), "twice")
	eq(view.steps(_rich([0, 3]), 0.0, _below(SCREEN)).size(), 0, "nothing left to do while it stands")


func test_every_number_of_lots_has_its_champions_on_the_squarest_screen() -> void:
	for size: Vector2i in [SQUARE_SCREEN, SCREEN]:
		var view := await _blank(size)
		for count in range(1, 9):
			for champions: Array in [[0], range(count)]:
				view.show_town(_helper()._lots(count, champions), 0.0, _below(size))
				var said := "%s, %d lots, %d champions" % [size, count, champions.size()]
				eq(_helper()._standing(view), champions, said)
				var last := -INF
				for i: int in _helper()._standing(view):
					var box := _helper()._on_screen(view, view.get_node("Built/Champ%d" % i))
					check(box.position.x > last and box.end.x <= size.x, "%s: champion %d %s in the row" % [said, i, box])
					last = box.end.x


# A champion's card is on the street, but their older rewards are at their lot: the "+4" stays behind with them.
func test_a_champions_count_of_older_rewards_stays_by_their_lot() -> void:
	for size: Vector2i in _helper().SCREENS:
		var view := await _blank(size)
		view.show_town(_rich([1]), 0.0, _below(size))
		var chip := view.signs.get_node_or_null("More1") as Control
		check(chip != null and chip.visible, "%s: a count of older rewards" % size)
		if chip == null:
			continue
		var feet := view.camera.unproject_position((view.get_node("Built/Champ1") as Node3D).position)
		check(chip.get_rect().end.y < feet.y, "%s: count %s behind the feet at %.0f" % [size, chip.get_rect(), feet.y])
		var champ := _helper()._on_screen(view, view.get_node("Built/Champ1/Toy"))
		check(not chip.get_rect().intersects(champ), "%s: count %s clear of the champion %s" % [size, chip.get_rect(),
			champ])
