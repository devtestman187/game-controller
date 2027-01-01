## The prizes in the trophy house's floors: every one stands inside its floor without touching the frame and fills
## it, more stars give a larger one, Rally's cup is gold or silver or absent, and all of it joins into the house's one
## mesh. Stars and prizes are the plan's table (section 1).
extends "res://tests/case.gd"

const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HouseMade := preload("res://tests/house_made.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## Every finished model, by name; "" is Rally's cup and car.
const PUZZLES: Array[String] = ["", "boat", "butterfly", "car", "castle", "dinosaur", "dragon", "fish", "house",
	"lighthouse", "robot", "rocket", "snowman", "sun", "tower", "tractor", "train", "tree", "windmill"]
## How much of the room's height or width a prize takes at least. Not more: the camera looks down into a low floor, so
## that what stands behind the floor's front edge loses up to 0.34 of its depth from its height (test_house_sight.gd).
const FILLS := 0.82
## A prize stays at least this far from ledge, pillars, wall and beam.
const CLEAR := 0.005
## The least a prize is lifted over its ledge, so that the stars in front hide little of it; twice that would float.
const STAR_CLEAR := 0.08
## The most the golden floor's prize stands over its stars' points: a quarter of a plain star's height.
const BEFORE_LIFT := 0.3
## house_cups.gd's gold: body, rims and shaded parts.
const GOLDS: Array[Color] = [Color("#ffc21a"), Color("#ffda55"), Color("#e39a12")]
## CIELAB lightness (0 to 100) between silver and gold, at least: seen apart without any color.
const LIGHTNESS_APART := 12.0


func test_every_prize_stands_inside_its_floor_and_fills_it() -> void:
	for puzzle in PUZZLES:
		for stars in range(1, 4):
			for houses: int in [4, 8]:
				for golden: bool in [false, true]:
					_stands_and_fills(HouseFloor.of(puzzle, stars, golden), houses)


func test_three_stars_give_a_larger_prize_than_one() -> void:
	for puzzle in PUZZLES:
		for houses: int in [4, 8]:
			var small := _placed(HouseFloor.of(puzzle, 1), houses).size
			var large := _placed(HouseFloor.of(puzzle, 3), houses).size
			check(large.y > small.y + 0.02 or large.x > small.x * 1.3,
				"%s, %d houses: 3 stars %s, 1 star %s" % [puzzle, houses, large, small])


func test_a_rally_floor_of_one_star_has_no_cup() -> void:
	for color: int in [0, 2, 3]:
		var look := PlayerLook.of_color(color)
		eq(_gold_corners(HousePrizes.raw("", 1, look)), 0, "gold corners with 1 star, color %d" % color)
		check(_gold_corners(HousePrizes.raw("", 3, look)) > 100, "a gold cup with 3 stars, color %d" % color)


func test_the_cup_stands_left_of_the_car() -> void:
	var arrays := HousePrizes.raw("", 3, PlayerLook.of_color(0))
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var right := -INF
	for i in points.size():
		if _is_gold(colors[i]):
			right = maxf(right, points[i].x)
	var box := _box(points)
	check(right > -INF and right < box.get_center().x + box.size.x * 0.1,
		"the gold ends at %s of %s to %s" % [right, box.position.x, box.end.x])


func test_silver_is_told_from_gold_by_lightness() -> void:
	var look := PlayerLook.of_color(2)
	var gold: PackedColorArray = HousePrizes.raw("", 3, look)[Mesh.ARRAY_COLOR]
	var silver: PackedColorArray = HousePrizes.raw("", 2, look)[Mesh.ARRAY_COLOR]
	eq(silver.size(), gold.size(), "the same shape")
	var apart := 0.0
	var changed := 0
	for i in mini(gold.size(), silver.size()):
		if not gold[i].is_equal_approx(silver[i]):
			apart += absf(_lightness(gold[i]) - _lightness(silver[i]))
			changed += 1
	check(changed > 200, "corners of the cup that differ: %d" % changed)
	check(changed > 0 and apart / changed >= LIGHTNESS_APART, "lightness apart: %s" % (apart / maxi(changed, 1)))


func test_a_statue_keeps_its_colors_and_its_winners() -> void:
	PlayerColors.use(0)
	var colors: PackedColorArray = HousePrizes.raw("dragon", 3, PlayerLook.of_color(0))[Mesh.ARRAY_COLOR]
	var seen: Dictionary[int, bool] = {}
	for color in colors:
		seen[Color(snappedf(color.r, 0.1), snappedf(color.g, 0.1), snappedf(color.b, 0.1)).to_rgba32()] = true
	# A small statue has at most 500 triangles, so 1500 corners.
	check(colors.size() > 600 and colors.size() <= 1500 and seen.size() >= 8, "%d corners, %d colors" % [colors.size(), seen.size()])
	var other: PackedColorArray = HousePrizes.raw("dragon", 3, PlayerLook.of_color(1))[Mesh.ARRAY_COLOR]
	check(colors != other, "another player's trophy has other accents")


func test_a_prize_follows_the_color_set_in_use() -> void:
	var look := PlayerLook.of_color(0)
	PlayerColors.use(0)
	var first: PackedColorArray = HousePrizes.raw("", 1, look)[Mesh.ARRAY_COLOR]
	PlayerColors.use(1)
	var second: PackedColorArray = HousePrizes.raw("", 1, look)[Mesh.ARRAY_COLOR]
	PlayerColors.use(0)
	check(first != second, "the car is in the set's blue")


func test_an_unknown_puzzle_still_gets_something_to_stand_there() -> void:
	var each := HouseFloor.of("no_such_puzzle", 2)
	var box := _placed(each, 4)
	check(HouseMesh.inside(each, 4, 0.0).encloses(box), "inside: %s" % box)
	check(box.size.y > 0.5, "seen: %s" % box.size)


func test_a_house_with_prizes_joins_into_one_surface() -> void:
	var look := PlayerLook.of_color(4)
	var floors: Array[HouseFloor] = [HouseFloor.of("rocket", 2), HouseFloor.of("", 3), HouseFloor.of("", 1, true)]
	var paint := StandardMaterial3D.new()
	var made := HouseMesh.new()
	made.add_base(look, 4)
	var foot := 1.19
	var prizes := 0
	for each in floors:
		HouseMade.add_prize(made, each, look, 4, foot)
		foot = made.add_floor(each, look, 4, foot)
		var points: PackedVector3Array = HousePrizes.raw(each.puzzle, each.stars, look)[Mesh.ARRAY_VERTEX]
		prizes += points.size() / 3
	made.add_roof(look, 4, foot)
	var mesh := made.mesh(paint)
	eq(mesh.get_surface_count(), 1, "surfaces")
	var bare := HouseMade.whole(floors, look, 4, paint)
	eq(_points(mesh).size() / 3, _points(bare).size() / 3 + prizes, "triangles")
	check(prizes > 1000, "prizes' triangles: %d" % prizes)


func test_a_house_of_eight_floors_stays_within_the_small_prizes_triangles() -> void:
	# The plan's limits: a statue floor at most 600 triangles on average, a cup and car floor at most 1100 (its cup
	# and its car have at most 500 each), base and roof with flag at most 1270.
	var look := PlayerLook.of_color(0)
	var statues := 0
	for puzzle: String in PUZZLES.slice(1):
		for stars in range(1, 4):
			statues += _floor_triangles(HouseFloor.of(puzzle, stars), look)
	var statue_mean := statues / (18 * 3)
	check(statue_mean <= 600, "a statue floor: %d on average, want at most 600" % statue_mean)
	var cups := 0
	for stars in range(1, 4):
		cups += _floor_triangles(HouseFloor.of("", stars), look)
	check(cups / 3 <= 1100, "a cup and car floor: %d on average, want at most 1100" % (cups / 3))
	var floors: Array[HouseFloor] = [HouseFloor.of("", 3), HouseFloor.of("castle", 3), HouseFloor.of("", 2),
		HouseFloor.of("windmill", 2), HouseFloor.of("", 1), HouseFloor.of("dragon", 1), HouseFloor.of("", 3, true),
		HouseFloor.of("boat", 3, true)]
	var made := HouseMesh.new()
	made.add_base(look, 4)
	var foot := 1.19
	for each in floors:
		HouseMade.add_prize(made, each, look, 4, foot)
		foot = made.add_floor(each, look, 4, foot)
	made.add_roof(look, 4, foot)
	var mesh := made.mesh(StandardMaterial3D.new())
	eq(mesh.get_surface_count(), 1, "surfaces")
	var total := _points(mesh).size() / 3
	print("MEASURE statue floor %d, cup floor %d, house of 8 floors %d triangles" % [statue_mean, cups / 3, total])
	# 4 * 600 + 4 * 1100 + 1270.
	check(total <= 8070, "8 floors: %d, want at most 8070" % total)


func _floor_triangles(each: HouseFloor, look: PlayerLook) -> int:
	var mesh := HouseMade.floor_with_prize(each, look, 4, StandardMaterial3D.new())
	return _points(mesh).size() / 3


func test_a_floor_with_its_prize_is_a_mesh_of_its_own_at_foot_zero() -> void:
	var each := HouseFloor.of("fish", 3)
	var look := PlayerLook.of_color(0)
	var paint := StandardMaterial3D.new()
	var mesh := HouseMade.floor_with_prize(each, look, 4, paint)
	eq(mesh.get_surface_count(), 1, "surfaces")
	check(mesh.surface_get_material(0) == paint, "the paint")
	var bare := HouseMade.one_floor(each, look, 4, paint)
	check(_points(mesh).size() > _points(bare).size() + 600, "the statue is in it")
	check(absf(mesh.get_aabb().position.y - bare.get_aabb().position.y) < CLEAR, "the floor's foot")


func test_a_raw_prize_is_made_ahead_in_steps_and_only_once() -> void:
	# Other files may have built the same prize already.
	HousePrizes._raw.clear()
	var look := PlayerLook.new(6, "cap")
	var each := HouseFloor.of("", 3)
	var steps := HousePrizes.ready_steps(each, look)
	check(steps.size() >= 2, "steps for a car and a cup not built yet: %d" % steps.size())
	for step in steps:
		step.run.call()
	eq(HousePrizes.ready_steps(each, look).size(), 0, "steps once it is made")
	check(is_same(HousePrizes.raw("", 3, look), HousePrizes.raw("", 3, look)), "the same mesh, not built again")


func test_a_statue_is_kept_once_for_a_color_whoever_wears_it() -> void:
	var first := HousePrizes.raw("dragon", 3, PlayerLook.new(2, "cap", PlayerLook.ANIMALS[0], PlayerLook.FACES[0]))
	var other := HousePrizes.raw("dragon", 3, PlayerLook.new(2, "", PlayerLook.ANIMALS[3], PlayerLook.FACES[2]))
	check(is_same(first, other), "another animal and face have the same statue")
	var blue := HousePrizes.raw("dragon", 3, PlayerLook.new(0, "cap", PlayerLook.ANIMALS[0], PlayerLook.FACES[0]))
	check(not is_same(first, blue), "another color has its own")


## The car alone is the one that also stands beside a cup: pressing it for a floor must not press that one.
func test_a_prize_leaves_the_car_it_is_made_from_as_it_was() -> void:
	HousePrizes._raw.clear()
	var look := PlayerLook.new(5, "cap")
	var car: PackedVector3Array = HouseCups.car(look).arrays[Mesh.ARRAY_NORMAL]
	var before := car.duplicate()
	HousePrizes.raw("", 1, look)
	var after: PackedVector3Array = HouseCups.car(look).arrays[Mesh.ARRAY_NORMAL]
	check(after == before, "the shared car's normals changed")


# The box of the prize alone, in a floor standing at 0.
func _placed(each: HouseFloor, houses: int) -> AABB:
	var made := HouseMesh.new()
	HouseMade.add_prize(made, each, PlayerLook.of_color(0), houses, 0.0)
	return made.mesh(StandardMaterial3D.new()).get_aabb()


func _stands_and_fills(each: HouseFloor, houses: int) -> void:
	# The golden floor's room is before its frame (test_house_tall_floor.gd), its foot over the stars.
	var room := HousePrizes.prize_room(each, houses, 0.0)
	var box := _placed(each, houses)
	var what := "%s, %d stars, %d houses, golden %s" % [each.puzzle, each.stars, houses, each.golden]
	check(room.grow(-CLEAR).encloses(box), "%s: %s not inside %s" % [what, box, room])
	# The stars end 0.245 over the ledge, 1.9 in front of a prize's middle; a look down of 6 degrees drops 0.2 on
	# that way, and the lift makes up the rest and more.
	var lift := box.position.y - room.position.y
	# Before the frame the golden prize comes further forward of the stars, and a near camera looking down needs a
	# little more to see it over them.
	var most := BEFORE_LIFT if each.golden else STAR_CLEAR * 2.0
	check(lift >= STAR_CLEAR and lift <= most, "%s: %.3f over the ledge" % [what, lift])
	var fill := maxf(box.size.y / room.size.y, box.size.x / room.size.x)
	check(fill >= FILLS, "%s: fills %.2f" % [what, fill])


func _box(points: PackedVector3Array) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box


func _points(mesh: ArrayMesh) -> PackedVector3Array:
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return points


func _is_gold(color: Color) -> bool:
	return GOLDS.any(func(gold: Color) -> bool:
		return absf(color.r - gold.r) + absf(color.g - gold.g) + absf(color.b - gold.b) < 0.012)


func _gold_corners(arrays: Array) -> int:
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var out := 0
	for color in colors:
		if _is_gold(color):
			out += 1
	return out


# CIELAB's L*, from the sRGB color.
func _lightness(color: Color) -> float:
	var linear := color.srgb_to_linear()
	var y := 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b
	return 116.0 * pow(y, 1.0 / 3.0) - 16.0 if y > 0.008856 else 903.3 * y
