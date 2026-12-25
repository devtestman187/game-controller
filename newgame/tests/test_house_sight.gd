## What the trophy house's camera sees of the prizes: nothing of one is behind the ledge under it, the floor or roof
## over it, a golden floor's beam or a pillar, on any floor of a house with 8 floors. The camera looks 6 degrees down
## from the front, 48 units away, at the middle of the tallest house's height; the outer houses of a row stand far to
## its side (6.5 apart up to 4 houses, 4.75 above). Every corner of a prize is projected, so that edges between
## corners are covered too.
extends "res://tests/case.gd"

const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const PUZZLES: Array[String] = ["boat", "butterfly", "car", "castle", "dinosaur", "dragon", "fish", "house",
	"lighthouse", "robot", "rocket", "snowman", "sun", "tower", "tractor", "train", "tree", "windmill"]
## 48 units along a view 6 degrees down: 48 * cos 6 to the front and 48 * sin 6 over the point looked at.
const EYE_Z := 47.737
const EYE_RISE := 5.017
## 1.19 foundation + 8 floors of 5 parts of 0.656 + 0.656 roof.
const TALLEST := 28.086
## The front of ledges and pillars, and of the roof's awning, which stands out further.
const FRONT_Z := 1.42
const ROOF_Z := 1.48
## How far over an edge a line of sight may graze.
const GRAZE := 0.002
const FLOORS := 8


func test_no_prize_is_behind_an_edge_a_pillar_or_the_roof() -> void:
	var hidden := 0
	var seen := 0
	var first := ""
	for kind in _kinds():
		for houses: int in [4, 8]:
			for level in FLOORS:
				var got := _hidden(kind, houses, level)
				hidden += got.x
				seen += got.y
				if got.x > 0 and first == "":
					first = "%s, floor %d of %d houses" % [kind.key(), level, houses]
	check(seen > 100000, "corners looked at: %d" % seen)
	eq(hidden, 0, "corners behind an edge, first at %s; of %d" % [first, seen])


# Every prize with every number of stars, and a golden floor's three-star one.
func _kinds() -> Array[HouseFloor]:
	# A golden beam and stouter pillars leave the least room, at both ends of the statue sizes.
	var out: Array[HouseFloor] = []
	for stars in range(1, 4):
		out.append(HouseFloor.of("", stars))
		for puzzle in PUZZLES:
			out.append(HouseFloor.of(puzzle, stars))
	out.append(HouseFloor.of("", 3, true))
	out.append(HouseFloor.of("castle", 1, true))
	return out


# (corners hidden, corners looked at) of the prize on this floor of a house whose floors are all like it, at either
# end of the row, seen both as the tallest house and beside the tallest one there can be.
func _hidden(each: HouseFloor, houses: int, level: int) -> Vector2i:
	var high := 0.656 * each.parts()
	var foot := 1.19 + level * high
	var made := HouseMesh.new()
	HousePrizes.add_to(made, each, PlayerLook.of_color(0), houses, foot)
	var points: PackedVector3Array = made.mesh(StandardMaterial3D.new()).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var own := 1.19 + FLOORS * high + 0.656
	var roofed := level == FLOORS - 1
	var out := Vector2i.ZERO
	var across := (houses - 1) * 0.5 * (6.5 if houses <= 4 else 4.75)
	var half := (4.55 if houses <= 4 else 3.08) * 0.5 - (0.3 if each.golden else 0.2)
	var ceiling := foot + high - (0.12 if each.golden else 0.0)
	for tallest: float in [own, TALLEST]:
		for side: float in [-1.0, 1.0]:
			var eye := Vector3(side * across, tallest * 0.5 + EYE_RISE, EYE_Z)
			for point in points:
				var low_at := _crossing(eye, point, FRONT_Z)
				var high_at := _crossing(eye, point, ROOF_Z if roofed else FRONT_Z)
				var behind := point.z < FRONT_Z and (low_at.y < foot + 0.615 - GRAZE or absf(low_at.x) > half + GRAZE)
				behind = behind or high_at.y > ceiling + GRAZE and point.z < high_at.z
				out += Vector2i(int(behind), 1)
	return out


# Where the line of sight to `point` passes the depth `z`.
func _crossing(eye: Vector3, point: Vector3, z: float) -> Vector3:
	return eye.lerp(point, (eye.z - z) / (eye.z - point.z))
