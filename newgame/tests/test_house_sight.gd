## What the trophy house's cameras see of the prizes: nothing of one is behind the ledge under it, the floor or roof
## over it, a golden floor's beam or a pillar. The cameras are the ones house_layout.gd gives, from the nearest (a
## short house's row, a closer view, a phone) to the farthest (the row of a 7 game party's tallest house), for 1 to 8
## houses at either end of the row. Every corner of a prize is looked at, so that edges between corners are covered too.
## The golden floor's prize stands before its frame, on top of a real tower: it covers no star, and neither the roof
## nor the floor's top edge is crossed by it.
extends "res://tests/case.gd"

const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const PUZZLES: Array[String] = ["boat", "butterfly", "car", "castle", "dinosaur", "dragon", "fish", "house",
	"lighthouse", "robot", "rocket", "snowman", "sun", "tower", "tractor", "train", "tree", "windmill"]
const SCREENS: Array[Vector2] = [Vector2(1920, 1080), Vector2(1280, 800), Vector2(1024, 768)]
## 3, 5 and 7 games, the last one counting twice.
const FLOORS_OF: Array[int] = [4, 6, 8]
## Foundation, a part, a floor of 3 stars (5 parts), the roof, and the front edge under each floor.
const BASE := 1.19
const PART := 0.656
const MOST_HIGH := 3.28
const ROOF := 0.656
## The front of ledges and pillars, and of the roof's awning, which stands out further.
const FRONT_Z := 1.42
const ROOF_Z := 1.48
## The faces of the stars, in front of all of a floor's frame; a golden floor's stars end this far over its foot
## (0.37 + 0.49 * (2 * size - 1), their size 1.4, and 1.296 for three in a narrow house).
const STAR_Z := 1.49
const STAR_TOP := 1.252
const STAR_TOP_NARROW := 1.150
## How far over an edge a line of sight may graze.
const GRAZE := 0.002
## The upright half angle of every camera (26 degrees).
const TAN_HALF := 0.23087


func test_no_prize_is_hidden_at_the_nearest_or_farthest_camera() -> void:
	var hidden := 0
	var seen := 0
	var first := ""
	for houses in range(1, 9):
		var kinds := _kinds(houses)
		for floors in FLOORS_OF:
			for i in kinds.size():
				# Lowest, middle and top floor in turn, so that each prize meets each of them in some row.
				var level: int = [0, floors / 2, floors - 1][(i + houses) % 3]
				# A golden floor is only ever a house's one newest: alone, or on top of the others.
				if kinds[i].golden:
					var tall := 1 if floors == FLOORS_OF[0] else floors - 1
					var newest := _hidden(kinds[i], houses, tall, tall - 1)
					hidden += newest.x
					seen += newest.y
					if newest.x > 0 and first == "":
						first = "%s, on top of %d, %d houses" % [kinds[i].key(), tall - 1, houses]
					continue
				var got := _hidden(kinds[i], houses, floors, level)
				hidden += got.x
				seen += got.y
				if got.x > 0 and first == "":
					first = "%s, floor %d of %d, %d houses" % [kinds[i].key(), level, floors, houses]
	check(seen > 1000000, "corners looked at: %d" % seen)
	eq(hidden, 0, "corners behind an edge, first at %s; of %d" % [first, seen])


# Rally's three prizes, a golden one, and every statue; a star count in turn.
func _kinds(houses: int) -> Array[HouseFloor]:
	var out: Array[HouseFloor] = [HouseFloor.of("", 1), HouseFloor.of("", 2), HouseFloor.of("", 3),
		HouseFloor.of("", 3, true), HouseFloor.of("castle", 1, true)]
	for i in PUZZLES.size():
		out.append(HouseFloor.of(PUZZLES[i], 1 + (i + houses) % 3))
	return out


# (corners hidden, corners looked at) of the prize on floor `level` of a house of `floors` such floors.
func _hidden(each: HouseFloor, houses: int, floors: int, level: int) -> Vector2i:
	var high := PART * each.parts()
	var foot := _foot(each, level)
	var points := _prize_points(each, houses, foot)
	# Over a golden floor, the newest, there is the roof alone.
	var own := foot + (floors - level) * high + ROOF
	var roofed := level == floors - 1
	var half := (4.55 if houses <= 4 else 3.08) * 0.5 - 0.2
	var ceiling := foot + high
	var star_top := foot + (STAR_TOP_NARROW if houses > 4 and each.stars == 3 else STAR_TOP)
	var out := Vector2i.ZERO
	var places := Layout.places(houses)
	# How often each eye looks at the house: a phone's is the same at both ends of the row, and so is a lone house's.
	var eyes: Dictionary[Vector3, int] = {}
	for x: float in [places[0].x, places[-1].x]:
		for from in _eyes(each, houses, Vector3(x, floors, level), own):
			eyes[from] = eyes.get(from, 0) + 1
	for from: Vector3 in eyes:
		for point in points:
			if each.golden:
				var covers := point.z < STAR_Z or _crossing(from, point, STAR_Z).y < star_top - GRAZE
				covers = covers or _crossing(from, point, ROOF_Z).y > ceiling + GRAZE
				out += Vector2i(int(covers), 1) * eyes[from]
				continue
			var low_at := _crossing(from, point, FRONT_Z)
			var high_at := _crossing(from, point, ROOF_Z if roofed else FRONT_Z)
			var behind := point.z < FRONT_Z and (low_at.y < foot + HouseMesh.ledge(each, houses) - GRAZE or absf(low_at.x) > half + GRAZE)
			behind = behind or high_at.y > ceiling + GRAZE and point.z < high_at.z
			out += Vector2i(int(behind), 1) * eyes[from]
	return out


# The prize's corners where they stand, each once: the floor's mesh is the frame and then the prize.
func _prize_points(each: HouseFloor, houses: int, foot: float) -> PackedVector3Array:
	var made := HouseMesh.new()
	HousePrizes.add_to(made, each, PlayerLook.of_color(0), houses, foot)
	var points: PackedVector3Array = made.mesh(StandardMaterial3D.new()).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var once: Dictionary[Vector3, bool] = {}
	for point in points:
		once[point] = true
	return PackedVector3Array(once.keys())


# Where the layout's cameras that show the floor are, as seen from the house's own middle; `spot` is (the house's x, its floors, the floor's level).
func _eyes(each: HouseFloor, houses: int, spot: Vector3, own: float) -> Array[Vector3]:
	var floors := int(spot.y)
	var foot := _foot(each, int(spot.z))
	var middle := Vector3(spot.x, foot + PART * each.parts() * 0.5, 0)
	var tallest := maxf(own, BASE + floors * MOST_HIGH + ROOF)
	var out: Array[Vector3] = []
	for view in SCREENS:
		var safe := Rect2(Vector2.ZERO, view)
		var cameras: Array[Transform3D] = [Layout.row(houses, own, view, safe),
			Layout.row(houses, tallest, view, safe),
			Layout.close([Vector3(spot.x, 0, 0)] as Array[Vector3], minf(foot, own - ROOF), own, view, safe)]
		for camera in cameras:
			if _in_view(camera, view, middle):
				out.append(camera.origin - Vector3(spot.x, 0, 0))
	# A phone shows its one house at the origin.
	var mine: Array[HouseFloor] = []
	for i in floors:
		mine.append(HouseFloor.of("", 3) if each.golden and i < floors - 1 else each)
	for view: Vector2 in [Vector2(956, 440), Vector2(844, 390)]:
		for progress: float in [0.0, 0.5, 1.0]:
			var camera := Layout.phone(mine, view, Rect2(Vector2.ZERO, view), progress)
			if _in_view(camera, view, Vector3(0, middle.y, 0)):
				out.append(camera.origin)
	return out


# Under a golden floor stand floors of 3 stars; under any other, floors like it.
func _foot(each: HouseFloor, level: int) -> float:
	return BASE + level * (MOST_HIGH if each.golden else PART * each.parts())


func _in_view(camera: Transform3D, view: Vector2, point: Vector3) -> bool:
	var q := camera.affine_inverse() * point
	return q.z < 0 and absf(q.y / q.z) <= TAN_HALF and absf(q.x / q.z) <= TAN_HALF * view.x / view.y


# Where the line of sight to `point` passes the depth `z`.
func _crossing(eye: Vector3, point: Vector3, z: float) -> Vector3:
	return eye.lerp(point, (eye.z - z) / (eye.z - point.z))
