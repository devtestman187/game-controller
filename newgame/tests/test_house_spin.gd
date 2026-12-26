## No prize vanishes in a hop's full turn. The 18 small statues have no back, so while a prize is turned away it is shown
## as its front half again (the angle less half a turn). The angles are worked out by hand.
extends "res://tests/case.gd"

const Motion := preload("res://scripts/house/house_motion.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const NEAR := 0.0005
const PUZZLES: Array[String] = ["boat", "butterfly", "car", "castle", "dinosaur", "dragon", "fish", "house",
	"lighthouse", "robot", "rocket", "snowman", "sun", "tower", "tractor", "train", "tree", "windmill"]
const MOMENTS := 24
## Grid points across a prize's width at rest.
const ACROSS := 48
## The cups and cars are closed: every point of what is seen of them has a face that looks at the camera, a share of 1
## at any turn, and that is what the turn itself leaves. The statues have it too at the calm turn; the line allows them
## a point in twenty for the hairline gaps between their parts at the widest turn drawn.
const LEAST_SHARE := 0.95


func test_a_turned_away_prize_shows_its_front_half_again() -> void:
	# Up to a quarter turn (pi / 2 = 1.570796) as it is, then half a turn less, and from three quarters (4.712389) on a
	# whole turn less; never more than 60 degrees (1.047198) to a side.
	var want: Dictionary[float, float] = {0.0: 0.0, 0.244346: 0.244346, -0.244346: -0.244346, 1.0: 1.0,
		1.5: 1.047198, 2.0: -1.047198, 2.6: -0.541593, 3.141593: 0.0, 4.0: 0.858407, 4.8: -1.047198,
		6.038840: -0.244346, 6.283185: 0.0}
	for angle: float in want:
		var got := Motion.shown_rad(angle)
		check(absf(got - want[angle]) < NEAR, "%s: got %s, want %s" % [angle, got, want[angle]])


func test_the_top_of_a_hop_shows_the_front() -> void:
	# Id 0 has turn phase 0 and period 5 s. At clock 0 the wiggle is 0; a hop that started 0.55 s before is at its top,
	# half round, so the corner 1 beside its axis and 0.2 before it stays right and in front, only drawn in by 0.22:
	# x = 1 - 0.22 - 1 = -0.22, z unchanged but for the drawing in: 0.2 * 0.78 - 0.2 = -0.044.
	var mark := Vector2(2.0, Motion.code(Motion.Kind.SWAY, 0, 0.0))
	var got := Motion.offset(mark, Vector3(1.0, 0.0, 0.2), Vector3.ZERO, 0.0, Vector2(0, -0.55))
	check(absf(got.x + 0.22) < NEAR and absf(got.z + 0.044) < NEAR, "got %s, want x -0.22, z -0.044" % got)


func test_no_prize_shows_its_back_in_a_hop() -> void:
	var look := PlayerLook.new()
	var prizes: Array[HouseFloor] = []
	for stars in range(1, 4):
		prizes.append(HouseFloor.of("", stars))
	for puzzle in PUZZLES:
		prizes.append(HouseFloor.of(puzzle, 3))
	for each in prizes:
		var worst := _worst_share(each, look)
		check(worst.x >= LEAST_SHARE, "%s %d stars: share %.3f at moment %d" % [
			each.puzzle, each.stars, worst.x, int(worst.y)])


# (the least share, its moment) over a hop: of the grid points the prize covers, the part that a face looking at the
# camera covers.
func _worst_share(each: HouseFloor, look: PlayerLook) -> Vector2:
	var mesh := HousePrizes.floor_with_prize(each, look, 4, null)
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var spins: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM0]
	var moving := PackedInt32Array()
	for i in range(0, marks.size(), 3):
		if Motion.kind_of(marks[i]) != Motion.Kind.STILL:
			moving.append_array([i, i + 1, i + 2])
	var id := Motion.id_of(marks[moving[0]])
	var cell := _wide(points, moving) / ACROSS
	var out := Vector2(INF, 0.0)
	for moment in MOMENTS:
		var hop := Vector2(id, -(moment + 0.5) / MOMENTS * Motion.HOP_SECONDS)
		var seen: Dictionary[Vector2i, bool] = {}
		var all: Dictionary[Vector2i, bool] = {}
		var now := PackedVector2Array()
		now.resize(3)
		for first in range(0, moving.size(), 3):
			for k in 3:
				var i := moving[first + k]
				var at := points[i] + Motion.offset(marks[i], points[i], Motion.unpacked(spins, i), 0.0, hop)
				now[k] = Vector2(at.x, at.y) / cell
			_cover(now, all, seen)
		var share := float(seen.size()) / all.size()
		if share < out.x:
			out = Vector2(share, moment)
	return out


# Marks the grid points inside the triangle, and those of one that looks at the camera (clockwise, x right and y up,
# which is how Godot knows a front face) in `seen` too.
func _cover(corners: PackedVector2Array, all: Dictionary[Vector2i, bool], seen: Dictionary[Vector2i, bool]) -> void:
	var front := (corners[1] - corners[0]).cross(corners[2] - corners[0]) < 0.0
	var low := corners[0].min(corners[1]).min(corners[2])
	var high := corners[0].max(corners[1]).max(corners[2])
	for x in range(ceili(low.x), floori(high.x) + 1):
		for y in range(ceili(low.y), floori(high.y) + 1):
			if Geometry2D.point_is_inside_triangle(Vector2(x, y), corners[0], corners[1], corners[2]):
				all[Vector2i(x, y)] = true
				if front:
					seen[Vector2i(x, y)] = true


func _wide(points: PackedVector3Array, moving: PackedInt32Array) -> float:
	var least := INF
	var most := -INF
	for i in moving:
		least = minf(least, points[i].x)
		most = maxf(most, points[i].x)
	return most - least
