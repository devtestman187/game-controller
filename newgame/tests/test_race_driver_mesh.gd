## The driver's poses, read off their vertices. In a mesh's units the face looks toward +Z, the driver's left is +X and
## the head is a ball of radius 1 about (0, 1.25, 0). Car "a" is a bear with no hat: nothing white far off the middle
## and nothing one-sided but the glints in its eyes, so what is white out there is a hand.
extends "res://tests/case.gd"

const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const PartyFace := preload("res://scripts/race/race_party_face.gd")
const Style := preload("res://scripts/style.gd")

const PLAIN := DriverState.Kind.PLAIN
const TURN := DriverState.Kind.TURN
const GAIN := DriverState.Kind.GAIN
const BUMP := DriverState.Kind.BUMP
const BUMPED := DriverState.Kind.BUMPED
const WIN := DriverState.Kind.WIN
## Each pose as [kind, side]; a turn has two.
const POSES: Array[Array] = [[PLAIN, 0], [TURN, -1], [TURN, 1], [BUMP, 0], [BUMPED, 0], [GAIN, 0], [WIN, 0]]
const HEAD_Y := 1.25
## Eyes and mouth end inside this; a hand's middle is outside it.
const FACE_HALF := 0.7
## The bear's snout starts its ink nose over this: the mouth is under it.
const UNDER_NOSE := 0.96
## A hand held ahead of the face is farther out than this.
const AHEAD := 1.12
## Vertex colors are kept in 8 bits a channel.
const COLOR_SLACK := 0.01

var _kit := Kit.new()


func _looks() -> Array[CarLook]:
	var out: Array[CarLook] = []
	for i in 4:
		out.append(CarLook.new("abcd"[i], i, CarParts.CAP_SIDE if i == 3 else CarParts.STAND_IN_HATS[i]))
	return out


func _points(mesh: ArrayMesh) -> PackedVector3Array:
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


# The box of the vertices of one color that pass `where`; an empty box when there are none.
func _box(mesh: ArrayMesh, color: Color, where: Callable) -> AABB:
	var points := _points(mesh)
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var out := AABB()
	var found := false
	for i in points.size():
		var near := absf(colors[i].r - color.r) < COLOR_SLACK and absf(colors[i].g - color.g) < COLOR_SLACK \
			and absf(colors[i].b - color.b) < COLOR_SLACK
		if near and where.call(points[i]):
			out = out.expand(points[i]) if found else AABB(points[i], Vector3.ZERO)
			found = true
	return out


# The white hand on one side, -1 or 1.
func _hand(mesh: ArrayMesh, x_sign: float) -> AABB:
	return _box(mesh, Kit.WHITE, func(p: Vector3) -> bool: return p.x * x_sign > FACE_HALF)


func test_every_mesh_is_one_surface() -> void:
	var built := DriverMesh.new(_kit, _looks())
	for look in _looks():
		for pose in POSES:
			var mesh := built.mesh_of(look.id, pose[0], pose[1])
			eq(mesh.get_surface_count(), 1, "surfaces of %s %s" % [look.id, pose])


func test_a_lookup_builds_nothing() -> void:
	var built := DriverMesh.new(_kit, _looks())
	for look in _looks():
		for pose in POSES:
			check(built.mesh_of(look.id, pose[0], pose[1]) == built.mesh_of(look.id, pose[0], pose[1]),
				"the same mesh twice for %s %s" % [look.id, pose])


func test_each_pose_of_each_car_is_its_own_mesh() -> void:
	var built := DriverMesh.new(_kit, _looks())
	var seen: Dictionary[ArrayMesh, bool] = {}
	for look in _looks():
		for pose in POSES:
			seen[built.mesh_of(look.id, pose[0], pose[1])] = true
	# 4 cars by 7 poses.
	eq(seen.size(), 28, "meshes")


func test_every_pose_but_plain_has_two_white_hands() -> void:
	var built := DriverMesh.new(_kit, _looks())
	for pose in POSES:
		var mesh := built.mesh_of("a", pose[0], pose[1])
		for x_sign: float in [-1.0, 1.0]:
			eq(_hand(mesh, x_sign).size != Vector3.ZERO, pose[0] != PLAIN, "hand %s of %s" % [x_sign, pose])


func test_gain_holds_both_hands_up_and_bump_holds_them_low_and_forward() -> void:
	var built := DriverMesh.new(_kit, _looks())
	for x_sign: float in [-1.0, 1.0]:
		var up := _hand(built.mesh_of("a", GAIN, 0), x_sign).get_center()
		check(up.y > HEAD_Y + 0.5, "gain hand %s above the head's middle: %s" % [x_sign, up])
		var low := _hand(built.mesh_of("a", BUMP, 0), x_sign).get_center()
		check(low.y < HEAD_Y and low.z > 1.0, "bump hand %s low and ahead: %s" % [x_sign, low])


func test_win_throws_one_arm_higher_than_gain() -> void:
	var built := DriverMesh.new(_kit, _looks())
	var gain := built.mesh_of("a", GAIN, 0)
	var win := built.mesh_of("a", WIN, 0)
	var high := _hand(win, 1.0).get_center().y
	var other := _hand(win, -1.0).get_center().y
	check(high > _hand(gain, 1.0).get_center().y + 0.6, "win's high hand %s over gain's" % high)
	check(absf(other - _hand(gain, -1.0).get_center().y) < 0.05, "win's other hand %s as gain's" % other)
	check(high > other + 0.6, "one hand higher: %s and %s" % [high, other])


func test_no_pose_reaches_past_the_sketch() -> void:
	var built := DriverMesh.new(_kit, _looks())
	# The sketch's farthest hand: middle (2.35, 2.45) with radius 0.45; its bump hands reach z = 1.6 + 0.45.
	for pose in POSES:
		for p in _points(built.mesh_of("a", pose[0], pose[1])):
			if absf(p.x) > 2.81 or p.y > 3.46 or p.z > 2.06:
				check(false, "%s reaches %s" % [pose, p])
				break
		checks += 1


## The approved sketch's hands (mockups' poses), the driver's right one (-X) first: the arms are out, not tucked in.
func test_the_hands_are_where_the_sketch_has_them() -> void:
	var built := DriverMesh.new(_kit, _looks())
	var want: Array[Array] = [[GAIN, Vector3(-1.65, 2.0, 0.1), Vector3(1.65, 2.0, 0.1)],
		[WIN, Vector3(-1.65, 2.0, 0.1), Vector3(1.8, 2.65, 0.1)],
		[BUMPED, Vector3(-1.85, 1.3, 0.0), Vector3(1.75, 0.35, 0.0)],
		[BUMP, Vector3(-0.85, 0.7, 1.55), Vector3(0.85, 0.7, 1.55)]]
	for row in want:
		var mesh := built.mesh_of("a", row[0], 0)
		for i in 2:
			# The face has white of its own (wide eyes, teeth): out to the side, or ahead for a bump, is the hand's.
			var side := -1.0 if i == 0 else 1.0
			var from := 0.42 if row[0] == BUMP else FACE_HALF
			var ahead := AHEAD if row[0] == BUMP else -INF
			var at := _box(mesh, Kit.WHITE, func(p: Vector3) -> bool:
				return p.x * side > from and p.z > ahead).get_center()
			var hand: Vector3 = row[i + 1]
			# A ball of ten flat sides: its box is a little off its middle.
			check(at.distance_to(hand) < 0.05, "%s hand at %s, want %s" % [row[0], at, hand])


func test_the_head_keeps_its_place_and_size() -> void:
	var built := DriverMesh.new(_kit, _looks())
	var skin := PlayerColors.of(0).lightened(0.45)
	# The skull alone: the ears have a lighter inside of the same paint, off it.
	var all := func(p: Vector3) -> bool: return ((p - Vector3(0, HEAD_Y, 0)) / SpeedCars.SKULL).length() < 1.02
	var plain := _box(built.mesh_of("a", PLAIN, 0), skin, all)
	check(plain.get_center().distance_to(Vector3(0, HEAD_Y, 0)) < 0.03, "plain head at %s" % plain.get_center())
	for pose in POSES:
		var head := _box(built.mesh_of("a", pose[0], pose[1]), skin, all)
		check(head.get_center().distance_to(plain.get_center()) < 0.03, "%s head at %s" % [pose, head.get_center()])
		# A turned head's box differs a little, as its ball has 14 flat sides.
		check((head.size - plain.size).length() < 0.08, "%s head of %s, plain %s" % [pose, head.size, plain.size])


func test_only_bumped_has_wide_white_eyes() -> void:
	var built := DriverMesh.new(_kit, _looks())
	for pose: Array in [[PLAIN, 0], [BUMP, 0], [BUMPED, 0], [GAIN, 0], [WIN, 0]]:
		var mesh := built.mesh_of("a", pose[0], pose[1])
		# The eyes lie on the head; a hand held ahead of the face is farther out.
		var eye := _box(mesh, Kit.WHITE, func(p: Vector3) -> bool:
			return p.x > 0.0 and p.x < FACE_HALF and p.y > HEAD_Y - 0.1 and p.y < 1.75 and p.z < 1.05)
		eq(eye.size.y > 0.42, pose[0] == BUMPED, "white of the eye in %s is %s high" % [pose, eye.size.y])


func _mouth(mesh: ArrayMesh) -> AABB:
	return _box(mesh, Kit.INK, func(p: Vector3) -> bool:
		return absf(p.x) < 0.42 and p.y < UNDER_NOSE and p.z > 0.6)


# The dark of the eye on the driver's left.
func _eye(mesh: ArrayMesh) -> AABB:
	return _box(mesh, Kit.INK, func(p: Vector3) -> bool:
		return p.x > 0.05 and p.x < FACE_HALF and p.y > 1.2 and p.y < 1.75 and p.z > 0.6)


func test_bumped_has_a_small_round_mouth() -> void:
	var mouth := _mouth(DriverMesh.new(_kit, _looks()).mesh_of("a", BUMPED, 0)).size
	check(mouth.x < 0.45 and mouth.x / mouth.y > 0.7 and mouth.x / mouth.y < 1.3, "round and small: %s" % mouth)


func test_gain_and_win_laugh_with_happy_eyes() -> void:
	var built := DriverMesh.new(_kit, _looks())
	var plain := _mouth(built.mesh_of("a", PLAIN, 0)).size
	var tongue := Color("#f28b8b")
	for kind: DriverState.Kind in [GAIN, WIN]:
		var mesh := built.mesh_of("a", kind, 0)
		var mouth := _mouth(mesh).size
		# The mouth on a snout is three quarters the size of the plain head's.
		# A smile is a wide thin line, the open mouth round: as high again as the line and more.
		check(mouth.x > 0.35 and mouth.y > plain.y * 1.5, "open mouth %s: %s, plain %s" % [kind, mouth, plain])
		var inside := _box(mesh, tongue, func(p: Vector3) -> bool: return absf(p.x) < 0.25)
		check(inside.size.x > 0.2, "a tongue in %s" % kind)
		# A shut, laughing eye is an arch: wider than it is high, where the plain eye is higher than wide.
		var eye := _eye(mesh).size
		check(eye.x > eye.y * 1.3, "arched eye in %s: %s" % [kind, eye])


## At rest the picked face, here the smile; a bump grits its teeth (test_toy_in_games).
func test_the_plain_and_turn_mouths_smile() -> void:
	var built := DriverMesh.new(_kit, _looks())
	for pose: Array in [[PLAIN, 0], [TURN, -1], [TURN, 1]]:
		var mesh := built.mesh_of("a", pose[0], pose[1])
		# A turned head is turned back, so that left and right are the face's own.
		var back := Basis(Vector3.UP, deg_to_rad(30.0 * pose[1]))
		var middle := -INF
		var corners: Array[float] = [-INF, -INF]
		var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var points := _points(mesh)
		for i in points.size():
			var p := back * points[i]
			if colors[i].get_luminance() > Kit.INK.get_luminance() + 0.02 or p.y > UNDER_NOSE or p.y < 0.6 \
					or p.z < 0.6 or absf(p.x) > 0.42:
				continue
			if absf(p.x) < 0.04:
				middle = maxf(middle, p.y)
			elif absf(p.x) > 0.15:
				var side := 0 if p.x < 0.0 else 1
				corners[side] = maxf(corners[side], p.y)
		for corner in corners:
			check(corner > middle + 0.06, "%s mouth: corner top %.2f, middle top %.2f" % [pose, corner, middle])


# The color seen at (x, y) from before the face: that of the frontmost triangle there.
func _front_color(mesh: ArrayMesh, x: float, y: float) -> Color:
	var points := _points(mesh)
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var out := Color.BLACK
	var nearest := -INF
	for first in range(0, points.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x, y, 10), Vector3.FORWARD, points[first],
			points[first + 1], points[first + 2])
		if hit != null:
			var at: Vector3 = hit
			if at.z > nearest:
				nearest = at.z
				out = colors[first]
	return out


func test_the_laughing_mouth_shows_its_tongue_under_thin_eyes() -> void:
	var built := DriverMesh.new(_kit, _looks())
	var tongue := Color("#f28b8b")
	for kind: DriverState.Kind in [GAIN, WIN]:
		var mesh := built.mesh_of("a", kind, 0)
		var mouth := _mouth(mesh)
		var inside := _box(mesh, tongue, func(p: Vector3) -> bool: return absf(p.x) < 0.3 and p.y < UNDER_NOSE)
		var share := inside.size.y / mouth.size.y
		check(share > 0.4,"%s tongue is %.2f of the mouth's height" % [kind, share])
		check(inside.size.x > mouth.size.x * 0.55, "%s tongue %s in mouth %s" % [kind, inside.size, mouth.size])
		check(_front_color(mesh, 0.0, inside.get_center().y).is_equal_approx(tongue), "%s tongue not in front" % kind)
		# The arch of a laughing eye, its thick stroke and all.
		check(_eye(mesh).size.y < 0.36,"%s eyes %.2f high" % [kind, _eye(mesh).size.y])


# Ink is what is as dark as the ink line; the topmost row of it in a column of the ranking's face, from `from` down.
func _ink_top(image: Image, x: int, from: int) -> int:
	for y in range(from, image.get_height()):
		var color := image.get_pixel(x, y)
		if color.a > 0.9 and color.get_luminance() < Style.INK.get_luminance() + 0.1:
			return y
	return -1


func test_the_rankings_plain_face_smiles() -> void:
	var image := PartyFace.paint(PlayerColors.of(0), "ears").get_image()
	# The mouth is under y = 85 and about the middle column, 64; 10 to each side are its corners.
	var middle := _ink_top(image, 64, 85)
	for x: int in [54, 74]:
		var corner := _ink_top(image, x, 85)
		check(corner > 0 and corner <= middle - 3, "mouth at x %d from y %d, middle from %d" % [x, corner, middle])


func test_the_rankings_laughing_face_shows_its_tongue() -> void:
	var image := PartyFace.paint(PlayerColors.of(0), "ears", true).get_image()
	var pink := 0
	var ink := 0
	# The open mouth's box: under its top edge, 87, down to 105.
	for y in range(89, 105):
		for x in range(46, 83):
			var color := image.get_pixel(x, y)
			pink += 1 if color.is_equal_approx(Color("#f28b8b")) else 0
			ink += 1 if color.get_luminance() < Style.INK.get_luminance() + 0.05 else 0
	var share := float(pink) / maxi(1, pink + ink)
	check(share > 0.35, "tongue is %.2f of the open mouth" % share)


func test_a_turn_looks_and_steers_into_the_bend() -> void:
	var built := DriverMesh.new(_kit, _looks())
	for side: int in [-1, 1]:
		var mesh := built.mesh_of("a", TURN, side)
		# side 1 is the driver's right, which is -X.
		var inside := -float(side)
		var face := _box(mesh, Kit.INK, func(p: Vector3) -> bool: return p.z > 0.4 and p.y < 1.7).get_center()
		check(face.x * inside > 0.2, "face turned in at side %d: %s" % [side, face])
		var low := _hand(mesh, inside).get_center().y
		var high := _hand(mesh, -inside).get_center().y
		check(high > low + 0.5, "inner hand %s under the outer %s at side %d" % [low, high, side])


func test_turning_left_is_the_mirror_of_turning_right() -> void:
	var built := DriverMesh.new(_kit, _looks())
	var left := built.mesh_of("a", TURN, -1)
	var right := built.mesh_of("a", TURN, 1)
	check(_points(left) != _points(right), "the two sides differ")
	eq(_points(left).size(), _points(right).size(), "vertices")
	var there: Dictionary[Vector3i, bool] = {}
	for p in _points(right):
		there[Vector3i((p * 100.0).round())] = true
	var missing := 0
	var colors: PackedColorArray = left.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var points := _points(left)
	for i in points.size():
		var p := points[i]
		# The glint sits on the same side of both eyes.
		var own := Basis(Vector3.UP, deg_to_rad(-30.0)) * (p - Vector3(0, HEAD_Y, 0))
		if colors[i].is_equal_approx(Kit.WHITE) and absf(own.x) < FACE_HALF and own.z > 0.6:
			continue
		# A glint on the right has no twin on the left either: only what is not one is looked up.
		var key := Vector3i((Vector3(-p.x, p.y, p.z) * 100.0).round())
		var found := false
		# A rounding edge may put the same point one step aside.
		for n in 27:
			found = found or there.has(key + Vector3i(n % 3 - 1, n / 3 % 3 - 1, n / 9 - 1))
		missing += 0 if found else 1
	eq(missing, 0, "left vertices with no mirror on the right")
