## The moment after a game on a standing town: floors and roofs are posed at a time and end exactly where they stood.
## Heights are house_sizes' sums by hand: 1.19 foundation, 0.656 a part, a floor is 2 parts plus its stars.
extends "res://tests/case.gd"

const HouseTown := preload("res://scripts/house/house_town.gd")
const Show := preload("res://scripts/house/house_moment_show.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const HousePaint := preload("res://scripts/house/house_paint.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const SCREEN := Vector2i(1920, 1080)
const NEAR := 0.01


## A town that counts how often it is asked for the row's camera, which is worked out anew each time.
class CountingTown extends HouseTown:
	var asks := 0

	func row_eye() -> Transform3D:
		asks += 1
		return super()


static func _lots(newest: Array, games := 1) -> Array[ViewLot]:
	var out: Array[ViewLot] = []
	for i in newest.size():
		var lot := ViewLot.new()
		lot.seat = i + 1
		lot.name = "Mia"
		lot.look = PlayerLook.of_color(i)
		var text: String = newest[i]
		for game in games - 1:
			lot.entries.append(Entry.of_text("-3"))
		lot.entries.append(Entry.of_text(text))
		lot.cheers = text.begins_with("-3")
		out.append(lot)
	return out


func _town(lots: Array[ViewLot], screen := SCREEN) -> HouseTown:
	var town := HouseTown.new()
	await mount(town, screen)
	town.show_town(lots, 0, 0)
	await settle()
	return town


static func _part(town: HouseTown, house: int, name: String) -> MeshInstance3D:
	return town.house_of(house).get_node_or_null(name) as MeshInstance3D


# Everything the moment may move, as one list.
static func _seen(town: HouseTown, houses: int) -> Array:
	var out: Array = [town.camera.transform, town.signs.modulate, _alpha(town.signs)]
	for i in houses:
		if town.house_of(i) == null:
			continue
		for name: String in ["Under", "Newest", "Roof"]:
			var part := _part(town, i, name)
			if part != null:
				out.append([part.position, part.visible])
		var toy := town.toy_of(i)
		out.append(toy.position)
		for arm: String in ["ArmLeft", "ArmRight"]:
			out.append((toy.get_node(arm) as Node3D).transform)
	return out


static func _plus(town: HouseTown) -> Array[Label]:
	var out: Array[Label] = []
	for node in town.find_children("Plus*", "Label", true, false):
		out.append(node as Label)
	return out


func test_a_double_entry_stands_as_one_tall_floor_apart() -> void:
	var town := await _town(_lots(["-2x", "-2"], 2))
	check(_part(town, 0, "Under") == null, "no second floor apart")
	# An older 3-star floor is 5 parts: 1.19 + 3.28 = 4.47; the golden 2-star floor is 8 parts: 9.718.
	check(absf(_part(town, 0, "Newest").position.y - 4.47) < NEAR, "the tall floor")
	check(absf(_part(town, 0, "Roof").position.y - 9.718) < NEAR, "roof")


func test_the_start_has_no_new_floor_and_a_lower_roof() -> void:
	var town := await _town(_lots(["-3", "-1x"]))
	var show := Show.new(town, _lots(["-3", "-1x"]))
	var roof := _part(town, 0, "Roof").position.y
	var toy := town.toy_of(0).position.y
	var two := _part(town, 1, "Roof").position.y
	show.pose(0.0)
	eq([_part(town, 0, "Newest").visible, _part(town, 1, "Newest").visible], [false, false], "new floors seen")
	# 5 parts are 3.28; a golden 1-star floor is 6 parts, 3.936.
	check(absf(roof - _part(town, 0, "Roof").position.y - 3.28) < NEAR, "roof on the old floors")
	check(absf(toy - town.toy_of(0).position.y - 3.28) < NEAR, "toy on it")
	check(absf(two - _part(town, 1, "Roof").position.y - 3.936) < NEAR, "roof under a double")


func test_eight_seconds_and_finish_leave_the_town_as_it_stood() -> void:
	var lots := _lots(["-1x", "-2x", "-3x"], 3)
	var town := await _town(lots)
	var before := _seen(town, 3)
	var show := Show.new(town, lots)
	for time_s: float in [0.0, 1.0, 2.2, 5.5, 8.0]:
		show.pose(time_s)
	eq(_seen(town, 3), before, "at 8 s")
	show.pose(5.5)
	check(_seen(town, 3) != before, "something moved at 5.5 s")
	show.finish()
	eq(_seen(town, 3), before, "after finish")
	eq(_plus(town).size(), 0, "signs left")
	eq(show.is_over(), true, "over")
	show.pose(2.0)
	eq(_seen(town, 3), before, "a pose after finish")


## Nothing can be posed out of the tree, and the town may come back.
func test_a_town_out_of_the_tree_is_left_as_it_stood() -> void:
	var lots := _lots(["-3", "-1"])
	var town := await _town(lots)
	var before := _places(town)
	var show := Show.new(town, lots)
	show.pose(1.0)
	check(_places(town) != before, "something moved at 1 s")
	var parent := town.get_parent()
	parent.remove_child(town)
	show.finish()
	eq(_places(town), before, "after finish")
	parent.add_child(town)


static func _places(town: HouseTown) -> Array:
	var out: Array = []
	for i in 2:
		var newest := _part(town, i, "Newest")
		out.append([newest.visible, newest.position, _part(town, i, "Roof").position, town.toy_of(i).position,
			(town.toy_of(i).get_node("ArmLeft") as Node3D).transform])
	return out


func test_a_pose_does_not_depend_on_the_one_before() -> void:
	var lots := _lots(["-1", "-3"])
	var town := await _town(lots)
	var show := Show.new(town, lots)
	show.pose(2.0)
	var first := _seen(town, 2)
	for time_s: float in [7.9, 5.0, 0.0, 8.0, 2.0]:
		show.pose(time_s)
	eq(_seen(town, 2), first, "2 s again")
	show.finish()


func test_the_camera_goes_to_the_winner_and_the_writing_fades() -> void:
	var lots := _lots(["-1", "-3", "-2"], 5)
	var town := await _town(lots)
	var row := town.camera.transform
	var show := Show.new(town, lots)
	show.pose(5.5)
	check(town.camera.transform.origin.z < row.origin.z - 3.0, "closer: %s" % town.camera.transform.origin)
	check(absf(town.camera.transform.origin.x - town.toy_of(1).global_position.x) < 1.0, "at the winner")
	eq(_alpha(town.signs), 0.0, "writing faded")
	var arm := town.toy_of(1).get_node("ArmLeft") as Node3D
	check(arm.transform.basis.y.y > 0.7, "the arm is up: %s" % arm.transform.basis.y)
	show.finish()
	eq(town.camera.transform, row, "back")


## Who won is not told before the winner's floor has come: until the cheer their toy stands like the others.
func test_the_winner_stands_calm_until_the_cheer() -> void:
	var lots := _lots(["-3", "-1"])
	var town := await _town(lots)
	var built := town.toy_of(0).get_node("ArmLeft") as Node3D
	var up := built.transform.basis.y.normalized()
	var calm := (town.toy_of(1).get_node("ArmLeft") as Node3D).transform.basis.y.normalized()
	var show := Show.new(town, lots)
	for time_s: float in [0.0, 1.0, 2.0]:
		show.pose(time_s)
		var way := built.transform.basis.y.normalized()
		check(way.distance_to(calm) < NEAR, "at %s s the arm points %s, a calm one %s" % [time_s, way, calm])
	show.pose(8.0)
	check(built.transform.basis.y.normalized().distance_to(up) < NEAR, "up again at the end")
	show.finish()


## Close to the winner's floor and toy, not to the whole tower: a 3-star floor (3.28) with roof, toy and hop is under
## 9 of the units that fill about 880 px, so the floor alone is over 250 px; with three floors it would be under 220.
func test_close_up_the_new_floor_is_large() -> void:
	var lots := _lots(["-1", "-3"], 7)
	var town := await _town(lots)
	var show := Show.new(town, lots)
	show.pose(5.5)
	var floor := _part(town, 1, "Newest")
	var front := floor.global_position + Vector3(0, 0, 1.5)
	var high := town.camera.unproject_position(front).y - town.camera.unproject_position(front + Vector3(0, 3.28, 0)).y
	check(high >= 250.0, "the floor is %s px high" % high)
	show.finish()


func test_prizes_hold_still_until_finish() -> void:
	var lots := _lots(["-1"])
	var town := await _town(lots)
	var show := Show.new(town, lots)
	eq(HousePaint.is_still(), false, "before")
	show.pose(1.0)
	eq(HousePaint.is_still(), true, "while posing")
	show.finish()
	eq(HousePaint.is_still(), false, "after finish")


## How clearly the item is seen: its own alpha times that of everything it hangs in.
static func _alpha(item: CanvasItem) -> float:
	var out := 1.0
	while item != null:
		out *= item.modulate.a
		item = item.get_parent() as CanvasItem
	return out


## A town that stands late is still fading in, and that fade writes the signs' own alpha after the moment's pose. The
## groups of 1 and 3 stars end at 2.6 s, so at 3.1 s the camera is half way and at 5.5 s it is close.
func test_a_fade_cannot_show_the_names_while_the_camera_glides_or_is_close() -> void:
	var lots := _lots(["-1", "-3"])
	var town := await _town(lots)
	var show := Show.new(town, lots)
	for time_s: float in [3.1, 5.5]:
		show.pose(time_s)
		town.signs.modulate.a = 1.0
		eq(_alpha(town.signs), 0.0, "the names at %s s" % time_s)
	show.finish()
	eq(_alpha(town.signs), 1.0, "seen again after it")


## With two taken places of four the row is laid out for two (at -3.25 and 3.25), not for four (-9.75 to 9.75): the
## camera goes to where the town put the second player, whose floor is then in the middle of the 1920 wide picture.
func test_the_close_view_looks_where_the_town_stands_the_winner() -> void:
	var lots := _lots(["-1", "-3", "-1", "-1"])
	lots[2].free = true
	lots[3].free = true
	var town := await _town(lots)
	var show := Show.new(town, lots)
	show.pose(5.5)
	var x := town.camera.unproject_position(_part(town, 1, "Newest").global_position).x
	check(absf(x - 960.0) < 20.0, "the winner's floor is at x %s" % x)
	show.finish()


## A free lot moves the others, so what the first house is compared with is a town built anew from the same lots.
func test_a_player_who_left_is_no_error() -> void:
	var lots := _lots(["-3", "-1", "-2"])
	var town := await _town(lots)
	var show := Show.new(town, lots)
	show.pose(1.0)
	lots[1].free = true
	town.show_town(lots, 0, 0)
	await settle()
	show.pose(2.5)
	show.pose(5.0)
	show.finish()
	eq(town.house_of(1) == null, true, "the house is gone")
	var after := _seen(town, 1)
	unmount()
	eq(after, _seen(await _town(lots), 1), "the first house as in a town built without the player")


func test_the_plus_signs_are_gold_large_and_made_once() -> void:
	var lots := _lots(["-2", "-1x"])
	var town := await _town(lots)
	var show := Show.new(town, lots)
	show.pose(3.0)
	var signs := _plus(town)
	var texts := signs.map(func(label: Label) -> String: return label.text)
	texts.sort()
	eq(texts, ["+2", "+2"], "one a floor; the golden one counts its star twice")
	var ids := signs.map(func(label: Label) -> int: return label.get_instance_id())
	for label in signs:
		check(label.visible and label.modulate.a > 0.9, "%s is seen" % label.name)
		check(label.get_theme_font_size("font_size") >= 40, "size %d" % label.get_theme_font_size("font_size"))
		check(label.get_theme_constant("outline_size") > 0, "outlined")
		check(Rect2(Vector2.ZERO, Vector2(SCREEN)).encloses(label.get_global_rect()), "%s in picture" % label.name)
	show.pose(4.0)
	show.pose(3.0)
	eq(_plus(town).map(func(label: Label) -> int: return label.get_instance_id()), ids, "the same signs")
	show.finish()


func test_the_rows_camera_is_asked_for_only_when_it_may_have_changed() -> void:
	var town := CountingTown.new()
	var viewport := await mount(town, SCREEN)
	town.show_town(_lots(["-3", "-1"]), 0, 0)
	await settle()
	var show := Show.new(town, _lots(["-3", "-1"]))
	for picture in 20:
		show.pose(picture * 0.4)
	eq(town.asks, 1, "once for twenty pictures")
	town.show_crown(true)
	show.pose(1.0)
	show.pose(1.1)
	eq(town.asks, 2, "once more for a town that was built")
	viewport.size = Vector2i(1280, 800)
	await settle()
	show.pose(1.2)
	show.pose(1.3)
	eq(town.asks, 3, "once more for another screen")
	eq(town.camera.transform.basis, town.row_eye().basis, "the camera still looks as the row does")
	show.finish()
