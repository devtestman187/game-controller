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


# Everything a part of the picture covers, as a box.
static func _box(town: HouseTown, part: MeshInstance3D) -> Rect2:
	var box := part.mesh.get_aabb()
	var out := Rect2(town.camera.unproject_position(part.global_transform * box.get_endpoint(0)), Vector2.ZERO)
	for corner in range(1, 8):
		out = out.expand(town.camera.unproject_position(part.global_transform * box.get_endpoint(corner)))
	return out


# The "+N" `sign` close up, against every house's front between its pillars (all stars and prizes) and every toy.
func _check_close_sign(town: HouseTown, sign: Label, lots: Array[ViewLot], screen: Vector2i, what: String) -> void:
	var rect := sign.get_global_rect()
	var text_px := sign.get_theme_font_size("font_size") * sign.get_global_transform().get_scale().y
	# A tenth of the picture; with two winners far apart, where that has no room, still 5 percent of it.
	var apart: bool = lots.size() == 8 and lots.filter(func(lot: ViewLot) -> bool: return lot.cheers).size() == 2
	var least := 0.05 if apart else 0.095
	check(text_px >= floorf(screen.y * least) and text_px <= screen.y * 0.11, "%s: text of %s px" % [what, text_px])
	check(Rect2(Vector2.ZERO, Vector2(screen)).encloses(rect), "%s: in the picture" % what)
	var house := int(str(sign.name).trim_prefix("Plus").split("_")[0])
	var room := (4.55 if lots.size() <= 4 else 3.08) * 0.5 - PILLAR
	for i in lots.size():
		var node := town.house_of(i).get_node("Newest") as MeshInstance3D
		var front := _front(town, node, room, -node.position.y + 1.19, node.mesh.get_aabb().end.y)
		check(not rect.intersects(front), "%s: over the floors of %d" % [what, i])
		for part: MeshInstance3D in town.toy_of(i).find_children("*", "MeshInstance3D", true, false):
			if part.is_visible_in_tree() and rect.intersects(_box(town, part)):
				check(false, "%s: over %s of toy %d" % [what, part.name, i])
		if i == house:
			var middle := rect.get_center().y
			check(middle > front.position.y and middle < front.end.y, "%s: level" % what)


## Close up the "+N" is about a tenth of the picture high and still beside its floor, on either side of it: beside a
## winner in the middle of low neighbors, between two winners, and among eight narrow houses.
func test_close_up_each_plus_is_a_tenth_high_and_over_no_star_prize_or_toy() -> void:
	var middle: Array = ["-1", "-3", "-1", "-1"]
	var two: Array = ["-3x", "-3", "-1", "-2"]
	var eight: Array = ["-1", "-2", "-1", "-3", "-1x", "-2", "-1", "-2"]
	var end: Array = ["-3", "-1"]
	# Two winners far apart among eight: the camera can hardly come closer, and the gaps between the houses are narrow.
	var far_in: Array = ["-1", "-3", "-1", "-2", "-1", "-2", "-3", "-1"]
	var far_out: Array = ["-3", "-1", "-1", "-2", "-1", "-2", "-1", "-3"]
	for screen: Vector2i in [Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(956, 440)]:
		for newest: Array in [middle, two, eight, end, far_in, far_out]:
			var lots := _lots(newest, 9)
			# Where one winner stands in the middle, the neighbors have 6 parts under their roofs (5.8 high) and the winner's
			# new floor starts after 8 (6.4 high): their toys stand level with it, where a "+N" halfway up would go.
			var winner := newest.find("-3")
			for i in lots.size():
				if (newest == middle or newest == eight) and absi(i - winner) == 1:
					lots[i].entries = [Entry.of_text("-1"), lots[i].entries[-1]]
			var town := await _town(lots, screen)
			var show := Show.new(town, lots)
			show.pose(5.5)
			var seen := 0
			for node in town.find_children("Plus*", "Label", true, false):
				var sign := node as Label
				if sign.visible:
					seen += 1
					_check_close_sign(town, sign, lots, screen, "%s %s %s" % [screen, newest, sign.name])
			check(seen > 0, "%s %s: no sign seen" % [screen, newest])
			show.finish()
			unmount()


## In the wide view the "+N" keeps its size: 64 px of a 1080 high picture between wide houses.
func test_in_the_wide_view_the_plus_keeps_its_size() -> void:
	var lots := _lots(["-3", "-1"], 9)
	var town := await _town(lots, Vector2i(1920, 1080))
	var show := Show.new(town, lots)
	show.pose(2.55)
	var sign := town.find_child("Plus0_0", true, false) as Label
	eq([sign.get_theme_font_size("font_size"), sign.scale], [64, Vector2.ONE], "wide")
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
