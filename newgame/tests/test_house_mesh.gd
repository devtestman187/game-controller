## The trophy house's mesh: how high and wide it is, one draw a house, its triangles, its stars, its colors and the
## room it leaves a prize. The sizes are worked out by hand from the plan: a part is 0.656, a floor has 2 parts and
## one per star, the foundation is 1.19 and the roof 0.656.
extends "res://tests/case.gd"

const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## The flag's knob ends this far over the roof, where the toy stands.
const FLAG_ADDS := 1.79
const NEAR := 0.001


func test_one_floor_house_is_as_high_as_its_parts_and_the_flag_adds_its_own() -> void:
	# 1.19 + 3 * 0.656 + 0.656 = 3.814
	var box := _whole(_floors(1, 1), 4).get_aabb()
	near(box.position.y, 0.0, "the foot")
	near(box.end.y, 3.814 + FLAG_ADDS, "the flag's top")


func test_eight_floors_of_three_stars_reach_their_height() -> void:
	# 1.19 + 8 * 5 * 0.656 + 0.656 = 28.086
	var floors := _floors(8, 3)
	near(_whole(floors, 8).get_aabb().end.y, 28.086 + FLAG_ADDS, "the flag's top")
	near(HouseMesh.toy_spot(floors).y, 28.086, "the toy stands on the roof")


func test_up_to_four_houses_are_wide_and_more_are_narrow() -> void:
	# The roof is widest: 4.55 + 0.7 and 3.08 + 0.7; all of it lies within the 3.0 of depth.
	for houses in range(1, 9):
		var box := _whole(_floors(2, 2), houses).get_aabb()
		near(box.size.x, 5.25 if houses <= 4 else 3.78, "width with %d houses" % houses)
		check(box.position.z >= -1.5 - NEAR and box.end.z <= 1.5 + NEAR, "depth %s" % box)


func test_a_whole_house_is_one_surface_with_the_given_paint() -> void:
	var paint := StandardMaterial3D.new()
	var mesh := HouseMesh.whole(_floors(8, 3), PlayerLook.of_color(0), 4, paint)
	eq(mesh.get_surface_count(), 1, "surfaces")
	check(mesh.surface_get_material(0) == paint, "the paint")


func test_floor_and_house_triangles_stay_within_the_limits() -> void:
	# A frame has at most 100, a star 16 more; base, roof and flag together 1270.
	for golden: bool in [false, true]:
		for stars in range(1, 4):
			var count := _triangles(HouseMesh.one_floor(HouseFloor.of("", stars, golden), PlayerLook.of_color(0), 4,
				StandardMaterial3D.new()))
			check(count >= 30 and count <= 100 + 16 * stars, "floor with %d stars: %d" % [stars, count])
	var one := _triangles(_whole(_floors(1, 3), 4))
	var eight := _triangles(_whole(_floors(8, 3), 4))
	var floor_count := (eight - one) / 7
	var rest := one - floor_count
	check(rest >= 30 and rest <= 1270, "base, roof and flag: %d" % rest)
	check(eight <= 1270 + 8 * 148, "8 floors: %d" % eight)


func test_each_floor_carries_as_many_stars_as_it_was_won_with() -> void:
	for golden: bool in [false, true]:
		for stars in range(1, 4):
			for houses: int in [1, 8]:
				var mesh := HouseMesh.one_floor(HouseFloor.of("", stars, golden), PlayerLook.of_color(5), houses,
					StandardMaterial3D.new())
				eq(_stars_on(mesh), stars, "stars, golden %s, %d houses" % [golden, houses])


func test_a_house_has_its_players_color_in_the_color_set_in_use() -> void:
	PlayerColors.use(0)
	check(_has_color(_whole(_floors(1, 1), 4), Color("#3494f3")), "blue of the first set")
	PlayerColors.use(1)
	var other := _whole(_floors(1, 1), 4)
	check(_has_color(other, Color("#3899f9")), "blue of the red-green set")
	check(not _has_color(other, Color("#3494f3")), "the first set's blue is gone")
	PlayerColors.use(0)


func test_a_golden_floor_is_framed_in_gold_and_not_the_players_color() -> void:
	var look := PlayerLook.of_color(0)
	var plain := HouseMesh.one_floor(HouseFloor.of("", 2), look, 4, StandardMaterial3D.new())
	var golden := HouseMesh.one_floor(HouseFloor.of("", 2, true), look, 4, StandardMaterial3D.new())
	check(_has_color(plain, Color("#3494f3")), "a plain floor has the player's blue")
	check(not _has_color(golden, Color("#3494f3")), "a golden floor has no blue")
	check(_has_color(golden, Color("#f2ad00")), "a golden floor has gold")


func test_the_pale_floor_is_see_through_and_as_high_as_a_one_star_floor() -> void:
	for houses: int in [1, 8]:
		var mesh := HouseMesh.pale_floor(houses)
		var paint := mesh.surface_get_material(0) as StandardMaterial3D
		check(paint != null and paint.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED, "see-through paint")
		for color in _colors(mesh):
			if color.a > 0.7:
				check(false, "a corner is not see-through: %s" % color)
				return
		near(mesh.get_aabb().end.y, 1.968, "3 parts high")
		near(mesh.get_aabb().size.x, 4.55 if houses == 1 else 3.08, "as wide as its house")


func test_the_room_inside_a_floor_is_between_ledge_pillars_and_wall() -> void:
	# Two stars: 4 parts = 2.624, less the ledge of 0.615, is 2.009. Its foot is the ledge's top.
	var room := HouseMesh.inside(HouseFloor.of("", 2), 4, 5.0)
	near(room.position.y, 5.615, "the room's foot")
	near(room.size.y, 2.009, "the room's height")
	check(room.size.x >= 3.9 and room.size.x < 4.55, "wide room %s" % room.size.x)
	check(room.size.z >= 2.5, "deep room %s" % room.size.z)
	var narrow := HouseMesh.inside(HouseFloor.of("", 2), 8, 5.0)
	check(narrow.size.x >= 2.4 and narrow.size.x < 3.08, "narrow room %s" % narrow.size.x)


func test_no_part_of_a_floor_reaches_into_its_room() -> void:
	for golden: bool in [false, true]:
		for houses: int in [4, 8]:
			var each := HouseFloor.of("", 3, golden)
			var mesh := HouseMesh.one_floor(each, PlayerLook.of_color(0), houses, StandardMaterial3D.new())
			var room := HouseMesh.inside(each, houses, 0.0).grow(-0.005)
			check(room.has_volume(), "a room %s" % room)
			var points := _points(mesh)
			for i in range(0, points.size(), 3):
				var box := AABB(points[i], Vector3.ZERO).expand(points[i + 1]).expand(points[i + 2])
				if box.intersects(room):
					check(false, "golden %s, %d houses: %s in %s" % [golden, houses, box, room])
					return


func test_the_writing_has_a_place_on_the_foundations_front() -> void:
	for houses: int in [4, 8]:
		var middle := HouseMesh.writing_middle(houses)
		var size := HouseMesh.writing_size(houses)
		near(middle.z, 1.5, "on the front")
		near(size.x, 5.17 if houses == 4 else 3.7, "as wide as the foundation")
		check(size.y >= 0.9 and middle.y - size.y * 0.5 >= 0.0 and middle.y + size.y * 0.5 <= 1.19, "within it")


func near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < NEAR, "%s: got %s, want %s" % [what, got, want])


func _floors(count: int, stars: int) -> Array[HouseFloor]:
	var out: Array[HouseFloor] = []
	for i in count:
		out.append(HouseFloor.of("", stars))
	return out


func _whole(floors: Array[HouseFloor], houses: int) -> ArrayMesh:
	return HouseMesh.whole(floors, PlayerLook.of_color(0), houses, StandardMaterial3D.new())


func _points(mesh: ArrayMesh) -> PackedVector3Array:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return points


func _colors(mesh: ArrayMesh) -> PackedColorArray:
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	return colors


func _triangles(mesh: ArrayMesh) -> int:
	return _points(mesh).size() / 3


func _has_color(mesh: ArrayMesh, want: Color) -> bool:
	for color in _colors(mesh):
		if absf(color.r - want.r) + absf(color.g - want.g) + absf(color.b - want.b) < 0.012:
			return true
	return false


# The stars are the bright yellow in front of the frame; each has one highest tip.
func _stars_on(mesh: ArrayMesh) -> int:
	var points := _points(mesh)
	var colors := _colors(mesh)
	var top := -1e9
	var tips: Array[int] = []
	for i in points.size():
		var c := colors[i]
		if points[i].z > 1.45 and c.r > 0.9 and c.g > 0.75 and c.b < 0.4:
			if points[i].y > top + NEAR:
				top = points[i].y
				tips.clear()
			var x := roundi(points[i].x * 100.0)
			if points[i].y > top - NEAR and not tips.has(x):
				tips.append(x)
	return tips.size()
