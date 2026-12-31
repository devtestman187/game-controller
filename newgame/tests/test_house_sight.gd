## What the trophy house's cameras see of the prizes: nothing of one is behind the ledge under it, the floor or roof
## over it, a golden floor's beam or a pillar. The cameras are the ones house_layout.gd gives, from the nearest (a
## short house's row, a closer view, a phone) to the farthest (the row of a 7 game party's tallest house), for 1 to 8
## houses at either end of the row. Every corner of a prize is looked at, so that edges between corners are covered too.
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
				# A golden floor is only ever a house's one newest: it is looked at as the only floor.
				if kinds[i].golden:
					if floors != FLOORS_OF[0]:
						continue
					var alone := _hidden(kinds[i], houses, 1, 0)
					hidden += alone.x
					seen += alone.y
					if alone.x > 0 and first == "":
						first = "%s alone, %d houses" % [kinds[i].key(), houses]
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
	var foot := BASE + level * high
	var points := _prize_points(each, houses, foot)
	var own := BASE + floors * high + ROOF
	var roofed := level == floors - 1
	var half := (4.55 if houses <= 4 else 3.08) * 0.5 - (0.3 if each.golden else 0.2)
	var ceiling := foot + high - (0.12 if each.golden else 0.0)
	var out := Vector2i.ZERO
	var places := Layout.places(houses)
	for x: float in [places[0].x, places[-1].x]:
		for eye in _eyes(each, houses, Vector3(x, floors, level), own):
			var from := eye - Vector3(x, 0, 0)
			for point in points:
				var low_at := _crossing(from, point, FRONT_Z)
				var high_at := _crossing(from, point, ROOF_Z if roofed else FRONT_Z)
				var behind := point.z < FRONT_Z and (low_at.y < foot + HouseMesh.ledge(each, houses) - GRAZE or absf(low_at.x) > half + GRAZE)
				behind = behind or high_at.y > ceiling + GRAZE and point.z < high_at.z
				out += Vector2i(int(behind), 1)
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


# The layout's cameras that show the floor; `spot` is (the house's x, its floors, the floor's level).
func _eyes(each: HouseFloor, houses: int, spot: Vector3, own: float) -> Array[Vector3]:
	var floors := int(spot.y)
	var foot := BASE + int(spot.z) * PART * each.parts()
	var middle := Vector3(spot.x, foot + PART * each.parts() * 0.5, 0)
	var tallest := BASE + floors * MOST_HIGH + ROOF
	var out: Array[Vector3] = []
	for view in SCREENS:
		var safe := Rect2(Vector2.ZERO, view)
		var cameras: Array[Transform3D] = [Layout.row(houses, own, view, safe),
			Layout.row(houses, tallest, view, safe),
			Layout.close([Vector3(spot.x, 0, 0)] as Array[Vector3], minf(foot, own - ROOF), own, view, safe)]
		for camera in cameras:
			if _in_view(camera, view, middle):
				out.append(camera.origin)
	# A phone shows its one house at the origin.
	var mine: Array[HouseFloor] = []
	for i in floors:
		mine.append(each)
	for view: Vector2 in [Vector2(956, 440), Vector2(844, 390)]:
		for progress: float in [0.0, 0.5, 1.0]:
			var camera := Layout.phone(mine, view, Rect2(Vector2.ZERO, view), progress)
			if _in_view(camera, view, Vector3(0, middle.y, 0)):
				out.append(camera.origin + Vector3(spot.x, 0, 0))
	return out


func _in_view(camera: Transform3D, view: Vector2, point: Vector3) -> bool:
	var q := camera.affine_inverse() * point
	return q.z < 0 and absf(q.y / q.z) <= TAN_HALF and absf(q.x / q.z) <= TAN_HALF * view.x / view.y


# Where the line of sight to `point` passes the depth `z`.
func _crossing(eye: Vector3, point: Vector3, z: float) -> Vector3:
	return eye.lerp(point, (eye.z - z) / (eye.z - point.z))
