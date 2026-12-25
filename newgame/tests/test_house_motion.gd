## The prizes and the flags move a little (plan section 10): a prize's foot stays, its top never leaves its floor, no
## two prizes are in step, a pause holds everything, one prize of the street hops, and a house stays one mesh and one
## draw with one material. The times and distances are worked out by hand.
extends "res://tests/case.gd"

const Motion := preload("res://scripts/house/house_motion.gd")
const HousePaint := preload("res://scripts/house/house_paint.gd")
const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const HouseSight := preload("res://scripts/house/house_sight.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")

const NEAR := 0.0005
## A corner may come this near to a pillar, a beam or a ledge and no nearer (test_house_prizes.gd's CLEAR).
const CLEAR := 0.0049
const PUZZLES: Array[String] = ["", "boat", "butterfly", "car", "castle", "dinosaur", "dragon", "fish", "house",
	"lighthouse", "robot", "rocket", "snowman", "sun", "tower", "tractor", "train", "tree", "windmill"]


func test_a_swaying_corner_leans_by_its_height_and_the_foot_stays() -> void:
	# Color 0, no part under it: period 3.2 s, phase 0. A quarter period is 0.8 s, sin = 1: 2 high * tan 2.5 deg.
	var mark := Vector2(2.0, Motion.code(Motion.Kind.SWAY, 0))
	_near(Motion.offset(mark, 0.8), Vector3(0.087322, 0, 0), "a quarter period")
	_near(Motion.offset(mark, 2.4), Vector3(-0.087322, 0, 0), "three quarters")
	# Half the share, half the way.
	_near(Motion.offset(Vector2(2.0, Motion.code(Motion.Kind.SWAY, 0, 0.5)), 0.8), Vector3(0.043661, 0, 0), "half")
	for clock: float in [0.0, 0.5, 0.8, 1.7, 2.4, 100.3]:
		_near(Motion.offset(Vector2(0.0, mark.y), clock), Vector3.ZERO, "the foot at %s s" % clock)


func test_a_bob_only_lowers() -> void:
	# Half a period, 1.6 s: 2 high * 0.03 down.
	var mark := Vector2(2.0, Motion.code(Motion.Kind.BOB, 0))
	_near(Motion.offset(mark, 1.6), Vector3(0, -0.06, 0), "half a period")
	_near(Motion.offset(mark, 0.0), Vector3.ZERO, "at the start")


func test_only_the_hopping_prize_hops() -> void:
	# Half a hop of 0.7 s: crouched by 2 * 0.14 and lifted 0.1, so 0.18 down. The sway of prize 5 is left out: x only.
	var mark := Vector2(2.0, Motion.code(Motion.Kind.SWAY, 5, 0.0))
	_near(Motion.offset(mark, 10.35, Vector2(5, 10.0)), Vector3(0, -0.18, 0), "the hopping one")
	_near(Motion.offset(mark, 10.35, Vector2(6, 10.0)), Vector3.ZERO, "another one")
	_near(Motion.offset(mark, 10.8, Vector2(5, 10.0)), Vector3.ZERO, "after the hop")
	# The foot leaves the floor at the middle of the hop.
	_near(Motion.offset(Vector2(0.0, mark.y), 10.35, Vector2(5, 10.0)), Vector3(0, 0.1, 0), "the foot in the air")


func test_the_flag_waves_at_its_free_end_and_stays_on_its_pole() -> void:
	var pole := Vector2(0.0, Motion.code(Motion.Kind.FLAG, 0))
	var end := Vector2(0.7, pole.y)
	var most := 0.0
	for i in 40:
		_near(Motion.offset(pole, i * 0.1), Vector3.ZERO, "on the pole at %s s" % (i * 0.1))
		most = maxf(most, absf(Motion.offset(end, i * 0.1).y))
	check(most > 0.08 and most <= 0.0901, "the free end waves up to 0.09: %s" % most)


func test_no_two_prizes_of_the_street_are_in_step() -> void:
	var ids: Array[int] = []
	# Four players' houses with floors of 5 parts, then of 3 and 4.
	for color in 4:
		var foot := Sizes.BASE_HIGH
		for parts: int in [0, 5, 4, 3, 5]:
			foot += Sizes.PART * parts
			ids.append(Motion.prize_id(color, foot))
	for i in ids.size():
		for k in range(i + 1, ids.size()):
			var apart := absf(Motion.period_s(ids[i]) - Motion.period_s(ids[k]))
			var turned := absf(Motion.phase(ids[i]) - Motion.phase(ids[k]))
			if apart < 0.02 and minf(turned, 1.0 - turned) < 0.02:
				check(false, "prizes %d and %d move in step" % [ids[i], ids[k]])
		check(Motion.period_s(ids[i]) >= 3.0 and Motion.period_s(ids[i]) <= 5.0, "period of %d" % ids[i])
	check(ids.size() == 20, "20 prizes")


func test_a_gleam_crosses_a_cup_now_and_then_and_nothing_else() -> void:
	var cup := Vector2(1.0, Motion.code(Motion.Kind.BOB, 0, 1.0, true))
	var other := Vector2(1.0, Motion.code(Motion.Kind.BOB, 0))
	var lit := 0
	var brightest := 0.0
	# 7 s in steps of 0.05 s.
	for i in 140:
		var at := Motion.gleam(cup, -0.6, i * 0.05)
		lit += int(at > 0.0)
		brightest = maxf(brightest, at)
		eq(Motion.gleam(other, -0.6, i * 0.05), 0.0, "no gleam on what is no cup")
	check(brightest > 0.8, "it gets bright: %s" % brightest)
	check(lit > 0 and lit < 12, "and only briefly: %d of 140 steps" % lit)


func test_every_prize_stays_in_its_floor_and_in_sight_while_it_moves() -> void:
	for puzzle in PUZZLES:
		for stars in range(1, 4):
			for houses: int in [4, 8]:
				_stays_in(HouseFloor.of(puzzle, stars), houses, Sizes.BASE_HIGH)
	# Golden floors, high up, and every hat (a hat or an antenna is the widest and highest of a car).
	for hat: String in CarParts.DEFAULT_HAT_BY_COLOR:
		# One color for all: what a prize's shape depends on is the hat.
		var look := PlayerLook.new(0, hat)
		for houses: int in [4, 8]:
			_stays_in(HouseFloor.of("", 3, true), houses, Sizes.BASE_HIGH + Sizes.PART * 35, look)
			_stays_in(HouseFloor.of("", 1, true), houses, Sizes.BASE_HIGH, look)


func test_a_house_is_one_mesh_and_one_draw_in_the_moving_paint() -> void:
	var house := _built(false)
	var body := house.get_node("Body") as MeshInstance3D
	eq(body.mesh.get_surface_count(), 1, "surfaces")
	eq(body.mesh.surface_get_material(0) == HousePaint.material(), true, "in the moving paint")
	var seen := _kinds(body.mesh)
	check(seen[Motion.Kind.STILL] > 0, "walls and stars are still")
	check(seen[Motion.Kind.SWAY] > 0 and seen[Motion.Kind.BOB] > 0, "some sway, some bob: " + str(seen))
	# The cloth: 4 quads of 2 triangles.
	eq(seen[Motion.Kind.FLAG], 24, "the flag's corners")
	house.free()


func test_the_newest_floor_apart_moves_as_it_does_in_the_body() -> void:
	var apart := _built(true)
	var settled := _built(false)
	var parted: Array[float] = []
	for part: String in ["Body", "Newest", "Roof"]:
		parted.append_array(_codes((apart.get_node(part) as MeshInstance3D).mesh))
	var whole := _codes((settled.get_node("Body") as MeshInstance3D).mesh)
	parted.sort()
	whole.sort()
	eq(parted.size(), whole.size(), "corners")
	eq(parted == whole, true, "the same marks")
	check(not whole.is_empty() and whole[-1] > 0.0, "with something to move")
	apart.free()
	settled.free()


func test_only_a_cup_gleams() -> void:
	var look := PlayerLook.new()
	# The gold cup's corners, counted on the cup alone; the lone car of 1 star has none.
	var cup_points: PackedVector3Array = HouseCups.gold(look.ink()).arrays[Mesh.ARRAY_VERTEX]
	eq(_gleaming(HouseFloor.of("", 3), look), cup_points.size(), "gold cup and car")
	eq(_gleaming(HouseFloor.of("", 1), look), 0, "a car alone")
	eq(_gleaming(HouseFloor.of("castle", 3), look), 0, "a statue")


func test_still_holds_the_clock_and_the_paint() -> void:
	HousePaint.tick(0.5, 9000001)
	var from := HousePaint.clock()
	HousePaint.still(true)
	HousePaint.tick(0.5, 9000002)
	eq(HousePaint.clock(), from, "the clock while still")
	eq(HousePaint.material().get_shader_parameter("moving"), 0.0, "the paint while still")
	HousePaint.still(false)
	HousePaint.tick(0.5, 9000003)
	eq(HousePaint.clock(), from + 0.5, "the clock again")
	# Two houses in one picture move it once.
	HousePaint.tick(0.5, 9000003)
	eq(HousePaint.clock(), from + 0.5, "once a picture")
	eq(HousePaint.material().get_shader_parameter("moving"), 1.0, "moving again")
	eq(HousePaint.material().get_shader_parameter("clock"), from + 0.5, "the paint's clock")


func test_every_few_seconds_one_prize_of_a_house_in_the_tree_hops() -> void:
	var house := _built(false)
	tree.root.add_child(house)
	# Color 0: floors of 5 and 4 parts, so the prizes stand on 0 and 5 parts.
	var mine: Array[int] = [0, 5]
	var hopped: Array[int] = []
	var frame := 9100000
	for i in 12:
		frame += 1
		var before := HousePaint.hop()
		HousePaint.tick(4.0, frame)
		check(HousePaint.hop() != before, "a new hop after 4 s")
		var id := int(HousePaint.hop().x)
		check(mine.has(id), "a prize of the house: %d" % id)
		if not hopped.has(id):
			hopped.append(id)
		eq(HousePaint.material().get_shader_parameter("hop"), HousePaint.hop(), "the paint hears of it")
	eq(hopped.size(), 2, "both prizes get a turn")
	tree.root.remove_child(house)
	HousePaint.tick(4.0, frame + 1)
	eq(int(HousePaint.hop().x), Motion.NO_PRIZE, "no house left, nothing hops")
	house.free()


func _built(apart: bool) -> House:
	var house := House.new()
	var floors: Array[HouseFloor] = [HouseFloor.of("", 3), HouseFloor.of("castle", 2)]
	house.build(floors, PlayerLook.new(), 4, apart)
	return house


func _near(got: Vector3, want: Vector3, what: String) -> void:
	check(got.distance_to(want) < NEAR, "%s: got %s, want %s" % [what, got, want])


func _marks(mesh: Mesh) -> PackedVector2Array:
	var kept: Variant = (mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var out := PackedVector2Array()
	if kept != null:
		out = kept
	return out


func _codes(mesh: Mesh) -> Array[float]:
	var out: Array[float] = []
	for mark in _marks(mesh):
		out.append(mark.y)
	return out


func _kinds(mesh: Mesh) -> Array[int]:
	var out: Array[int] = [0, 0, 0, 0]
	for mark in _marks(mesh):
		out[Motion.kind_of(mark)] += 1
	return out


func _gleaming(each: HouseFloor, look: PlayerLook) -> int:
	var count := 0
	for mark in _marks(HousePrizes.floor_with_prize(each, look, 4, null)):
		count += int(Motion.gleams(mark))
	return count


# Every moving corner of the floor's prize, at both ends of its sway or bob and through a hop.
func _stays_in(each: HouseFloor, houses: int, foot: float, look := PlayerLook.new()) -> void:
	var what := "%s %d stars, %d houses" % [each.puzzle, each.stars, houses]
	var mesh := HousePrizes.floor_with_prize(each, look, houses, null, foot)
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var marks := _marks(mesh)
	var room := HouseMesh.inside(each, houses, 0.0)
	var sight := HouseSight.slopes(each, houses, foot)
	var moving := PackedInt32Array()
	for i in marks.size():
		if Motion.kind_of(marks[i]) != Motion.Kind.STILL:
			moving.append(i)
	if moving.is_empty():
		check(false, "%s: nothing of the prize moves" % what)
		return
	var id := Motion.id_of(marks[moving[0]])
	var period := Motion.period_s(id)
	# Where sin is 1 and -1 and where the bob is lowest, and a hop started at each.
	var clocks: Array[float] = []
	for turns: float in [0.25, 0.5, 0.75, 1.0]:
		clocks.append(fposmod(turns - Motion.phase(id), 1.0) * period)
	var worst_side := -INF
	var worst_top := -INF
	var worst_low := INF
	var moved_most := 0.0
	for clock in clocks:
		for since: float in [-1.0, 0.15, 0.25, 0.35, 0.5]:
			var hop := Vector2(id, clock - since) if since > 0.0 else Vector2(Motion.NO_PRIZE, 0)
			for i in moving:
				var by := Motion.offset(marks[i], clock, hop)
				var at := points[i] + by
				var back := room.end.z - HousePrizes.BEHIND_FRONT - at.z
				var gap := HouseSight.EDGE_Z - room.end.z + HousePrizes.BEHIND_FRONT
				worst_side = maxf(worst_side, absf(at.x) + sight.z * (gap + back) - room.size.x * 0.5)
				worst_top = maxf(worst_top, at.y - room.end.y)
				worst_low = minf(worst_low, at.y - room.position.y)
				moved_most = maxf(moved_most, by.length())
	check(worst_side <= -CLEAR, "%s: %.4f past a pillar" % [what, worst_side])
	check(worst_top <= -CLEAR, "%s: %.4f past the top" % [what, worst_top])
	check(worst_low >= 0.0, "%s: %.4f into the ledge" % [what, worst_low])
	check(moved_most > 0.02, "%s: it moves no more than %.4f" % [what, moved_most])
