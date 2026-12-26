## What is written in the moment after a game: the foundation's number grows when the floor lands, and "+N" stands
## beside its floor, over no star and no prize. Times by house_moment's sums: the roofs lift for 0.6 s, a group of
## equal stars takes 1 s and its floor is in after 0.7 of it.
extends "res://tests/case.gd"

const HouseTown := preload("res://scripts/house/house_town.gd")
const Show := preload("res://scripts/house/house_moment_show.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## A floor is as wide as its house (4.55 up to 4 houses, 3.08 above), less a pillar of at least 0.2 at each side;
## stars and prize stand between the pillars. The house is 3 deep.
const PILLAR := 0.2
const FRONT_Z := 1.5


static func _lots(newest: Array, points: int) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in newest.size():
		var lot := ViewLot.new()
		lot.seat = i + 1
		lot.name = "Mia"
		lot.look = PlayerLook.of_color(i)
		lot.points = points
		var text: String = newest[i]
		for game in 2:
			lot.entries.append(Entry.of_text("-2"))
		lot.entries.append(Entry.of_text(text))
		lot.cheers = text.begins_with("-3")
		out.append(lot)
	return out


func _town(lots: Array[ViewLot], screen: Vector2i) -> HouseTown:
	var town := HouseTown.new()
	await mount(town, screen)
	town.show_town(lots, 0, 0)
	await settle()
	return town


static func _number(town: HouseTown, house: int) -> String:
	return (town.writing_of(house).find_child("Count", true, false) as Label).text


# 1 star lands at 1.3 s, 3 stars (second group) at 2.3 s.
func test_the_number_changes_when_the_floor_lands() -> void:
	var lots := _lots(["-1", "-3"], 9)
	var town := await _town(lots, Vector2i(1920, 1080))
	var show := Show.new(town, lots)
	for case: Array in [[0.0, "8", "6"], [1.2, "8", "6"], [1.4, "9", "6"], [2.2, "9", "6"], [2.4, "9", "9"]]:
		show.pose(case[0])
		eq([_number(town, 0), _number(town, 1)], [case[1], case[2]], "at %s s" % case[0])
	show.finish()
	eq(_number(town, 1), "9", "after it")


# A double entry is two floors, at 0.6 to 0.95 s and 1.1 to 1.45 s, 2 stars each.
func test_each_floor_of_a_double_entry_counts_as_it_lands() -> void:
	var lots := _lots(["-2x"], 9)
	var town := await _town(lots, Vector2i(1920, 1080))
	var show := Show.new(town, lots)
	for case: Array in [[0.0, "5"], [1.0, "7"], [1.5, "9"]]:
		show.pose(case[0])
		eq(_number(town, 0), case[1], "at %s s" % case[0])
	show.finish()


func test_no_plus_while_the_floor_is_on_its_way() -> void:
	var lots := _lots(["-3"], 9)
	var town := await _town(lots, Vector2i(1920, 1080))
	var show := Show.new(town, lots)
	show.pose(1.2)
	eq((town.find_child("Plus0_0", true, false) as Label).visible, false, "still flying at 1.2 s")
	show.finish()


# A floor's front from height `low` to `high` and `half` to each side of its middle, as the camera sees it.
static func _front(town: HouseTown, node: Node3D, half: float, low: float, high: float) -> Rect2:
	var at := node.global_position + Vector3(0, 0, FRONT_Z)
	var out := Rect2(town.camera.unproject_position(at + Vector3(-half, low, 0)), Vector2.ZERO)
	for corner: Vector2 in [Vector2(half, low), Vector2(-half, high), Vector2(half, high)]:
		out = out.expand(town.camera.unproject_position(at + Vector3(corner.x, corner.y, 0)))
	return out


# Where a floor's stars and its prize are seen. Stars have a radius of 0.49, their middles 0.93 apart and 0.37 up;
# the prize stands over the ledge (0.615) and fills at most 0.93 of the room between the pillars.
static func _drawn(town: HouseTown, house: int, floor: String, stars: int, houses: int) -> Array[Rect2]:
	var node := town.house_of(house).get_node(floor) as MeshInstance3D
	var room := (4.55 if houses <= 4 else 3.08) * 0.5 - PILLAR
	var high := node.mesh.get_aabb().end.y
	return [_front(town, node, (stars - 1) * 0.93 * 0.5 + 0.49, 0.0, 0.86),
		_front(town, node, room * 0.93, 0.615, high)]


func test_each_plus_is_large_beside_its_floor_and_on_no_star_or_prize() -> void:
	var one: Array = ["-3"]
	var four: Array = ["-1", "-2", "-1x", "-2"]
	var eight: Array = ["-1", "-2", "-1", "-2", "-1x", "-2", "-1", "-2"]
	for screen: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(956, 440)]:
		for newest: Array in [one, four, eight]:
			var lots := _lots(newest, 9)
			var town := await _town(lots, screen)
			var show := Show.new(town, lots)
			show.pose(2.7)
			var what := "%s %d houses" % [screen, newest.size()]
			var seen := 0
			for node in town.find_children("Plus*", "Label", true, false):
				var sign := node as Label
				if not sign.visible:
					continue
				seen += 1
				var rect := sign.get_global_rect()
				var at := str(sign.name).trim_prefix("Plus").split("_")
				var house := int(at[0])
				var text: String = newest[house]
				var floor := "Under" if int(at[1]) == 0 and text.ends_with("x") else "Newest"
				var drawn := _drawn(town, house, floor, int(text[1]), newest.size())
				var own := drawn[0].merge(drawn[1])
				check(sign.get_theme_font_size("font_size") >= floori(screen.y * 0.05), "%s: size" % what)
				check(rect.position.x >= own.end.x, "%s: %s is not beside its floor" % [what, sign.name])
				check(rect.get_center().y > own.position.y and rect.get_center().y < own.end.y, "%s: level" % what)
				for i in newest.size():
					for each: String in ["Under", "Newest"]:
						var part := town.house_of(i).get_node_or_null(each) as MeshInstance3D
						if part == null or not part.visible:
							continue
						var theirs: String = newest[i]
						for seen_there in _drawn(town, i, each, int(theirs[1]), newest.size()):
							check(not rect.intersects(seen_there), "%s: %s over %s of %d" % [what, sign.name, each, i])
			check(seen > 0, what + ": no sign seen")
			show.finish()
			unmount()
