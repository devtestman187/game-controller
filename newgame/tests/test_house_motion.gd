## The prizes and the flags move (plan section 10): a prize turns to and fro about its own axis, it never leaves its
## floor's opening, no two prizes are in step, a pause eases everything to rest, one prize of the street hops with a
## full turn, and a house stays one mesh and one draw with one material. The times and distances are worked out by hand.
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
	_near(_on_axis(mark, 0.8), Vector3(0.087322, 0, 0), "a quarter period")
	_near(_on_axis(mark, 2.4), Vector3(-0.087322, 0, 0), "three quarters")
	# Half the share, half the way.
	_near(_on_axis(Vector2(2.0, Motion.code(Motion.Kind.SWAY, 0, 0.5)), 0.8), Vector3(0.043661, 0, 0), "half")
	for clock: float in [0.0, 0.5, 0.8, 1.7, 2.4, 100.3]:
		_near(_on_axis(Vector2(0.0, mark.y), clock), Vector3.ZERO, "the foot at %s s" % clock)


func test_a_bob_only_lowers() -> void:
	# Half a period, 1.6 s: 2 high * 0.03 down.
	var mark := Vector2(2.0, Motion.code(Motion.Kind.BOB, 0))
	_near(_on_axis(mark, 1.6), Vector3(0, -0.06, 0), "half a period")
	_near(_on_axis(mark, 0.0), Vector3.ZERO, "at the start")


func test_a_prize_turns_14_degrees_each_way_about_its_own_axis() -> void:
	# Id 0: a turn of 5 s from phase 0. The axis is at x 0, z 0.2; the corner is 1 to its right. At 14 degrees it is at
	# cos 14 = 0.970296 to the right. In depth, the prize being pressed to 0.15 and the turn using 0.4 of that, it goes
	# 0.06 * sin 14 = 0.014515 back: seen from the front the depth only says what is before what.
	var mark := Vector2(2.0, Motion.code(Motion.Kind.SWAY, 0, 0.0))
	var at := Vector3(1.0, 2.0, 0.2)
	var axis := Vector3(0.0, 0.2, 0.0)
	_near(Motion.offset(mark, at, axis, 1.25), Vector3(-0.029704, 0, -0.014515), "a quarter turn period")
	_near(Motion.offset(mark, at, axis, 3.75), Vector3(-0.029704, 0, 0.014515), "three quarters")
	_near(Motion.offset(mark, at, axis, 0.0), Vector3.ZERO, "at rest")
	_near(Motion.offset(mark, Vector3(0.0, 2.0, 0.2), axis, 1.25), Vector3.ZERO, "a corner on the axis")


func test_the_light_turns_with_the_prize() -> void:
	# A pressed face's normal: at a quarter turn the front looks right and the right side looks back.
	_near(Motion.turned_normal(Vector3.BACK, PI / 2.0), Vector3.RIGHT, "the front, a quarter turn")
	_near(Motion.turned_normal(Vector3.RIGHT, PI / 2.0), Vector3.FORWARD, "the side, a quarter turn")
	_near(Motion.turned_normal(Vector3.BACK, PI), Vector3.FORWARD, "the front, half a turn")
	# (0.6, 0, 0.8): x = 0.4 * 0.8 = 0.32, z = -0.6 / 0.4 = -1.5, made 1 long (1.533754).
	_near(Motion.turned_normal(Vector3(0.6, 0, 0.8), PI / 2.0), Vector3(0.208638, 0, -0.977993), "a slant")
	_near(Motion.turned_normal(Vector3(0.6, 0, 0.8), 0.0), Vector3(0.6, 0, 0.8), "at rest")


func test_only_the_hopping_prize_squashes_hops_and_lands() -> void:
	# A hop of 1.1 s, a fifth of it crouching and a fifth landing; the corner is on its axis, 2 high, lift 0.3.
	var mark := Vector2(2.0, Motion.code(Motion.Kind.SWAY, 5, 0.0))
	var spin := Vector3(0.0, 0.0, 0.3)
	var hop := Vector2(5, 10.0)
	# Takeoff: crouched by 2 * 0.16.
	_near(Motion.offset(mark, Vector3.ZERO, spin, 10.22, hop), Vector3(0, -0.32, 0), "the squash before")
	# Top of the jump: 0.3 up, drawn in by 2 * 0.22.
	_near(Motion.offset(mark, Vector3.ZERO, spin, 10.55, hop), Vector3(0, -0.14, 0), "in the air")
	# Drawn in to the sides too: a corner 1 beside its axis, half round and at most 14 degrees more, is 1 - 0.22 times
	# cos of that from it: 0.757 to 0.78.
	var beside := Vector3(1.0, 2.0, 0.0)
	var side := absf(beside.x + Motion.offset(mark, beside, spin, 10.55, hop).x)
	check(side > 0.756 and side < 0.781, "drawn in: %s" % side)
	_near(Motion.offset(Vector2(0.0, mark.y), Vector3.ZERO, spin, 10.55, hop), Vector3(0, 0.3, 0), "its foot")
	# The middle of the landing: 2 * 0.12.
	_near(Motion.offset(mark, Vector3.ZERO, spin, 10.99, hop), Vector3(0, -0.24, 0), "the squash on landing")
	_near(Motion.offset(mark, Vector3.ZERO, spin, 11.2, hop), Vector3.ZERO, "after the hop")
	_near(Motion.offset(mark, Vector3.ZERO, spin, 10.55, Vector2(6, 10.0)), Vector3.ZERO, "another one")


func test_the_hopping_prize_turns_once_round_in_the_air() -> void:
	var hop := Vector2(5, 10.0)
	var none := Vector2(Motion.NO_PRIZE, 0.0)
	# u = 0.1 crouching, 0.5 the top of the jump, 0.9 landed.
	var more: Array[float] = []
	for clock: float in [10.11, 10.55, 10.99]:
		more.append(Motion.turn_rad(5, clock, hop) - Motion.turn_rad(5, clock, none))
	check(absf(more[0]) < NEAR, "no turn before the takeoff: %s" % more[0])
	check(absf(more[1] - PI) < NEAR, "half round at the top: %s" % more[1])
	check(absf(more[2] - TAU) < NEAR, "once round when down: %s" % more[2])
	check(absf(Motion.turn_rad(6, 10.55, hop) - Motion.turn_rad(6, 10.55, none)) < NEAR, "another one does not")


func test_a_turn_eases_to_rest_the_short_way() -> void:
	# Under half a turn goes back to 0, over it goes on to the whole one, which looks the same as none.
	check(absf(Motion.eased(0.5, 0.5) - 0.25) < NEAR, "back: %s" % Motion.eased(0.5, 0.5))
	# TAU - (TAU - 5) * 0.5.
	check(absf(Motion.eased(5.0, 0.5) - 5.641593) < NEAR, "on: %s" % Motion.eased(5.0, 0.5))
	check(absf(Motion.eased(5.0, 1.0) - 5.0) < NEAR, "moving: %s" % Motion.eased(5.0, 1.0))


func test_a_corners_axis_and_lift_fit_into_4_bytes() -> void:
	var bytes := Motion.packed(Vector3(-1.2345, 0.5, 0.3))
	eq(bytes.size(), 4, "bytes")
	var got := Motion.unpacked(bytes, 0)
	check(absf(got.x + 1.2345) < 0.001 and absf(got.y - 0.5) < 0.001, "the axis: %s" % got)
	# The lift is rounded down, so that no hop goes higher than what fits.
	check(got.z <= 0.3 and got.z > 0.297, "the lift: %s" % got)


func test_the_flag_waves_at_its_free_end_and_stays_on_its_pole() -> void:
	var pole := Vector2(0.0, Motion.code(Motion.Kind.FLAG, 0))
	var end := Vector2(0.7, pole.y)
	var most := 0.0
	for i in 40:
		_near(_on_axis(pole, i * 0.1), Vector3.ZERO, "on the pole at %s s" % (i * 0.1))
		most = maxf(most, absf(_on_axis(end, i * 0.1).y))
	check(most > 0.12 and most <= 0.1301, "the free end waves up to 0.13: %s" % most)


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
			var turn_apart := absf(Motion.turn_period_s(ids[i]) - Motion.turn_period_s(ids[k]))
			var shift := absf(Motion.turn_phase(ids[i]) - Motion.turn_phase(ids[k]))
			if turn_apart < 0.02 and minf(shift, 1.0 - shift) < 0.02:
				check(false, "prizes %d and %d turn in step" % [ids[i], ids[k]])
		check(Motion.period_s(ids[i]) >= 3.0 and Motion.period_s(ids[i]) <= 5.0, "period of %d" % ids[i])
		var turn := Motion.turn_period_s(ids[i])
		check(turn >= 5.0 and turn <= 8.0, "turn period of %d: %s" % [ids[i], turn])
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
	for hat: String in CarParts.PICKABLE_HATS:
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
	eq(_spins(body.mesh).size(), _marks(body.mesh).size() * 4, "4 bytes a corner for the axis and the lift")
	var seen := _kinds(body.mesh)
	check(seen[Motion.Kind.STILL] > 0, "walls and stars are still")
	check(seen[Motion.Kind.SWAY] > 0 and seen[Motion.Kind.BOB] > 0, "some sway, some bob: " + str(seen))
	# The cloth: 4 quads of 2 triangles.
	eq(seen[Motion.Kind.FLAG], 24, "the flag's corners")
	house.free()


func test_every_number_the_paint_asks_for_is_given_to_it() -> void:
	var paint := HousePaint.material()
	var asked := RegEx.create_from_string("(?m)^uniform \\w+ (\\w+);")
	var found := asked.search_all(paint.shader.code)
	check(found.size() > 30, "uniforms without a start value: %d" % found.size())
	for one in found:
		var name := one.get_string(1)
		check(paint.get_shader_parameter(name) != null, "%s is not set" % name)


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


func test_a_cup_and_a_car_each_turn_about_their_own_middle() -> void:
	var look := PlayerLook.new()
	var both := _axes(HousePrizes.floor_with_prize(HouseFloor.of("", 3), look, 4, null))
	eq(both.size(), 2, "the gold cup and the car: " + str(both))
	both.sort()
	check(both.size() == 2 and both[0] < -0.4 and both[-1] > 0.4, "left and right of the middle: " + str(both))
	var alone := _axes(HousePrizes.floor_with_prize(HouseFloor.of("", 1), look, 4, null))
	check(alone.size() == 1 and absf(alone[0]) < 0.01, "the car alone turns about the middle: " + str(alone))


func test_still_eases_to_rest_in_a_third_of_a_second_and_back() -> void:
	var frame := 9200000
	var was := 1.0
	for on: bool in [true, false]:
		if on:
			HousePaint.hold(&"one")
		else:
			HousePaint.release(&"one")
		var from := HousePaint.clock()
		# Pictures of a 30th of a second: 11 of them are over a third of a second.
		for i in 11:
			frame += 1
			HousePaint.tick(1.0 / 30.0, frame)
			var now: float = HousePaint.material().get_shader_parameter("moving")
			check(absf(now - was) <= 0.11 and (now <= was if on else now >= was), "no snap: %s to %s" % [was, now])
			was = now
		eq(was, 0.0 if on else 1.0, "there after a third of a second")
		eq(HousePaint.clock() == from, on, "the clock holds while still")


func test_still_while_anyone_holds() -> void:
	HousePaint.hold(&"one")
	HousePaint.hold(&"two")
	HousePaint.release(&"one")
	eq(HousePaint.is_still(), true, "one still holds")
	HousePaint.release(&"two")
	eq(HousePaint.is_still(), false, "nobody holds")


func test_the_last_house_leaving_clears_every_hold() -> void:
	var house := _built(false)
	tree.root.add_child(house)
	HousePaint.hold(&"one")
	await tree.create_timer(0.6).timeout
	eq(_moving(), 0.0, "at rest under the hold")
	tree.root.remove_child(house)
	house.free()
	eq(HousePaint.is_still(), false, "no house, no hold")
	var next := _built(false)
	tree.root.add_child(next)
	await tree.create_timer(0.6).timeout
	eq(_moving(), 1.0, "a new house moves")
	tree.root.remove_child(next)
	next.free()
	HousePaint.release(&"one")


func test_a_hold_in_a_paused_tree_brings_the_prizes_to_rest() -> void:
	var house := _built(false)
	tree.root.add_child(house)
	await tree.create_timer(0.6).timeout
	eq(_moving(), 1.0, "moving before")
	tree.paused = true
	HousePaint.hold(&"one")
	await tree.create_timer(0.6).timeout
	var moving := _moving()
	tree.paused = false
	eq(moving, 0.0, "at rest, not frozen in the air")
	HousePaint.release(&"one")
	tree.root.remove_child(house)
	house.free()


func _moving() -> float:
	return HousePaint.material().get_shader_parameter("moving")


func test_still_holds_the_clock_and_the_paint() -> void:
	HousePaint.tick(0.5, 9000001)
	var from := HousePaint.clock()
	HousePaint.hold(&"one")
	HousePaint.tick(0.5, 9000002)
	eq(HousePaint.clock(), from, "the clock while still")
	eq(HousePaint.material().get_shader_parameter("moving"), 0.0, "the paint while still")
	HousePaint.release(&"one")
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


# A corner that stands on its own axis does not turn.
func _on_axis(mark: Vector2, clock: float) -> Vector3:
	return Motion.offset(mark, Vector3.ZERO, Vector3.ZERO, clock)


func _arrays(mesh: Mesh) -> Array:
	return (mesh as ArrayMesh).surface_get_arrays(0)


func _marks(mesh: Mesh) -> PackedVector2Array:
	var kept: Variant = _arrays(mesh)[Mesh.ARRAY_TEX_UV2]
	var out := PackedVector2Array()
	if kept != null:
		out = kept
	return out


func _spins(mesh: Mesh) -> PackedByteArray:
	var kept: Variant = _arrays(mesh)[Mesh.ARRAY_CUSTOM0]
	var out := PackedByteArray()
	if kept != null:
		out = kept
	return out


# The x of each axis that the mesh's moving corners turn about.
func _axes(mesh: Mesh) -> Array[float]:
	var spins := _spins(mesh)
	var marks := _marks(mesh)
	var out: Array[float] = []
	for i in marks.size():
		if Motion.kind_of(marks[i]) != Motion.Kind.STILL and spins.size() == marks.size() * 4:
			var x := snappedf(Motion.unpacked(spins, i).x, 0.01)
			if not out.has(x):
				out.append(x)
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


# Where a clock stands in a prize's sway or turn: at `turns` of a period from its phase.
func _clock_at(turns: float, period: float, phase: float) -> float:
	return fposmod(turns - phase, 1.0) * period


# (clock, how far into a hop or -1): both ends of the sway and of the bob, both ends of the turn, and a hop all through,
# in steps of a 24th, whose full turn is taken every 40 degrees or closer.
func _moments(id: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var sway := _clock_at(0.25, Motion.period_s(id), Motion.phase(id))
	for turns: float in [0.25, 0.5, 0.75, 1.0]:
		out.append(Vector2(_clock_at(turns, Motion.period_s(id), Motion.phase(id)), -1.0))
	for turns: float in [0.25, 0.75]:
		out.append(Vector2(_clock_at(turns, Motion.turn_period_s(id), Motion.turn_phase(id)), -1.0))
	for step in range(1, 24):
		out.append(Vector2(sway, step / 24.0))
	return out


# Every moving corner of the floor's prize, at every one of _moments: nothing leaves the opening, to the sides, the
# top, the foot, the back wall or the front.
func _stays_in(each: HouseFloor, houses: int, foot: float, look := PlayerLook.new()) -> void:
	var what := "%s %d stars, %d houses" % [each.puzzle, each.stars, houses]
	var mesh := HousePrizes.floor_with_prize(each, look, houses, null, foot)
	var points: PackedVector3Array = _arrays(mesh)[Mesh.ARRAY_VERTEX]
	var marks := _marks(mesh)
	var spins := _spins(mesh)
	# The golden floor's prize stands before the frame, where nothing hides it from the side.
	var room := HousePrizes.prize_room(each, houses, 0.0)
	var sight := Vector3.ZERO if each.golden else HouseSight.slopes(each, houses, foot)
	# A point that several triangles share moves once.
	var moving: Dictionary[Vector3, int] = {}
	for i in marks.size():
		if Motion.kind_of(marks[i]) != Motion.Kind.STILL:
			moving[points[i]] = i
	if moving.is_empty() or spins.size() != marks.size() * 4:
		check(false, "%s: nothing of the prize moves" % what)
		return
	var corners := PackedInt32Array(moving.values())
	var reached := _reached(mesh, corners, room, sight)
	check(reached[0] <= -CLEAR, "%s: %.4f past a pillar" % [what, reached[0]])
	check(reached[1] <= -CLEAR, "%s: %.4f past the top" % [what, reached[1]])
	check(reached[2] >= 0.0, "%s: %.4f into the ledge" % [what, reached[2]])
	check(reached[3] <= 0.0, "%s: %.4f out of the front or the back" % [what, reached[3]])
	check(reached[4] > 0.02, "%s: it moves no more than %.4f" % [what, reached[4]])
	# A hop that is seen from the sofa: the foot leaves the ledge by 0.2 at least.
	var lift := Motion.unpacked(spins, corners[0]).z
	check(lift >= 0.2, "%s: the hop lifts only %.3f" % [what, lift])


# [the most past a pillar as seen, past the top, the least over the foot, the most out of the front or back, the
# farthest any corner moves] over every one of _moments.
func _reached(mesh: Mesh, corners: PackedInt32Array, room: AABB, sight: Vector3) -> Array[float]:
	var points: PackedVector3Array = _arrays(mesh)[Mesh.ARRAY_VERTEX]
	var marks := _marks(mesh)
	var spins := _spins(mesh)
	var id := Motion.id_of(marks[corners[0]])
	var out: Array[float] = [-INF, -INF, INF, -INF, 0.0]
	for moment in _moments(id):
		var hop := Vector2(Motion.NO_PRIZE, 0)
		if moment.y >= 0.0:
			hop = Vector2(id, moment.x - moment.y * Motion.HOP_SECONDS)
		for i in corners:
			var by := Motion.offset(marks[i], points[i], Motion.unpacked(spins, i), moment.x, hop)
			var at := points[i] + by
			var back := room.end.z - HousePrizes.BEHIND_FRONT - at.z
			var gap := HouseSight.EDGE_Z - room.end.z + HousePrizes.BEHIND_FRONT
			out[0] = maxf(out[0], absf(at.x) + sight.z * (gap + back) - room.size.x * 0.5)
			out[1] = maxf(out[1], at.y - room.end.y)
			out[2] = minf(out[2], at.y - room.position.y)
			out[3] = maxf(out[3], maxf(at.z - room.end.z, room.position.z - at.z))
			out[4] = maxf(out[4], by.length())
	return out
