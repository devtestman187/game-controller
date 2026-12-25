## The town's numbers: where the lots and their spots are, and where the camera stands. Expected places are the approved
## look's, worked out by hand; the camera is checked with the engine's own projection, not with the layout's sums.
extends "res://tests/case.gd"

const Layout := preload("res://scripts/town/town_layout.gd")
const Lot := preload("res://scripts/town/town_lot.gd")

const SCREENS: Array[Vector2i] = [Vector2i(844, 390), Vector2i(1280, 800), Vector2i(1280, 720), Vector2i(1920, 1080)]
## Shares of the screen's height that are taken above and below the town.
const TAKEN: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.3, 0.24)]
## The share of the width left free at each side.
const SIDE := 0.015


func _xs(count: int) -> Array[float]:
	var out: Array[float] = []
	for lot: Lot in Layout.new(count).lots:
		out.append(snappedf(lot.middle_x, 0.001))
	return out


func _near(got: Vector3, want: Vector3, what: String) -> void:
	check(got.is_equal_approx(want), "%s: got %s, want %s" % [what, got, want])


func _size(got: float, want: float, what: String) -> void:
	check(is_equal_approx(got, want), "%s: got %s, want %s" % [what, got, want])


func test_from_three_lots_up_they_are_6_5_apart() -> void:
	eq(_xs(3), [-6.5, 0.0, 6.5] as Array[float], "3 lots")
	eq(_xs(4), [-9.75, -3.25, 3.25, 9.75] as Array[float], "4 lots")
	# 8 lots: 3.5 lots of 6.5 to each side of the middle.
	eq(_xs(8), [-22.75, -16.25, -9.75, -3.25, 3.25, 9.75, 16.25, 22.75] as Array[float], "8 lots")


func test_one_or_two_lots_are_12_4_apart() -> void:
	eq(_xs(1), [0.0] as Array[float], "1 lot")
	eq(_xs(2), [-6.2, 6.2] as Array[float], "2 lots")


func test_a_wrong_number_of_lots_is_held_to_1_to_8() -> void:
	eq(Layout.new(0).lots.size(), 1, "no lot")
	eq(Layout.new(9).lots.size(), 8, "nine lots")


func test_a_narrow_lot_has_the_approved_spots() -> void:
	# Seat 0 of 4 stands at x -9.75; the lawn is 0.06 up.
	var lot: Lot = Layout.new(4).lots[0]
	_near(lot.newest, Vector3(-9.0, 0.06, -5.5), "newest reward")
	eq(lot.older.size(), 3, "older rewards")
	if lot.older.size() == 3:
		_near(lot.older[0], Vector3(-11.9, 0.06, -0.7), "older, newest first")
		_near(lot.older[2], Vector3(-7.8, 0.06, -0.7), "oldest")
	_near(lot.toy, Vector3(-11.95, 0.06, -4.0), "toy")
	_near(lot.card, Vector3(-9.75, 0.06, 2.3), "name card")
	_near(lot.more, Vector3(-7.25, 0.06, 1.5), "+2")
	_size(lot.newest_scale, 0.082, "newest size")
	_size(lot.older_scale, 0.035, "older size")
	_size(lot.toy_scale, 0.95, "toy size")


func test_a_lot_alone_is_wide_with_the_older_rewards_beside_the_newest() -> void:
	var lot: Lot = Layout.new(1).lots[0]
	_near(lot.newest, Vector3(1.7, 0.06, -4.9), "newest reward")
	_near(lot.toy, Vector3(-3.7, 0.06, -3.4), "toy")
	_near(lot.card, Vector3(-3.7, 0.06, 0.4), "name card")
	_near(lot.more, Vector3(5.5, 0.06, -0.1), "+2")
	eq(lot.older.size(), 3, "older rewards")
	if lot.older.size() == 3:
		_near(lot.older[1], Vector3(1.6, 0.06, -0.6), "second older")
	_size(lot.toy_scale, 1.35, "toy size")


func test_the_camera_looks_down_33_degrees() -> void:
	var at := Layout.new(4).camera(Vector2(1920, 1080), 0.0, 0.0)
	# The sine of 33 degrees is 0.5446.
	eq(snappedf((at.basis * Vector3.FORWARD).y, 0.001), -0.545, "downward part of the view")


# The box, in pixels, round the corners of these lots, seen by a real camera that stands at `at`.
func _seen(camera: Camera3D, lots: Array[Lot]) -> Rect2:
	var box := Rect2(camera.unproject_position(lots[0].corners[0] if not lots[0].corners.is_empty() else Vector3.ZERO),
		Vector2.ZERO)
	for lot in lots:
		for corner in lot.corners:
			box = box.expand(camera.unproject_position(corner))
	return box


# Inside the free part of the screen, and touching it on two opposite sides: no nearer camera would do.
func _frames(box: Rect2, free: Rect2, what: String) -> void:
	check(free.grow(0.6).encloses(box), "%s: %s is not inside %s" % [what, box, free])
	var across := absf(box.position.x - free.position.x) < 1.0 and absf(box.end.x - free.end.x) < 1.0
	var upright := absf(box.position.y - free.position.y) < 1.0 and absf(box.end.y - free.end.y) < 1.0
	check(across or upright, "%s: %s does not reach two sides of %s" % [what, box, free])


func _camera_in(size: Vector2i) -> Camera3D:
	var camera := Camera3D.new()
	camera.fov = 26.0
	camera.far = 600.0
	await mount(camera, size)
	return camera


func _free(size: Vector2i, taken: Vector2) -> Rect2:
	return Rect2(size.x * SIDE, size.y * taken.x, size.x * (1.0 - 2.0 * SIDE), size.y * (1.0 - taken.x - taken.y))


func test_the_camera_is_as_near_as_all_lots_allow_at_every_screen() -> void:
	for size in SCREENS:
		var camera: Camera3D = await _camera_in(size)
		for taken in TAKEN:
			for count in range(1, 9):
				var layout := Layout.new(count)
				camera.transform = layout.camera(Vector2(size), size.y * taken.x, size.y * taken.y)
				_frames(_seen(camera, layout.lots), _free(size, taken),
					"%d lots at %s, taken %s" % [count, size, taken])


func test_the_camera_on_one_lot_frames_only_that_lot() -> void:
	var size := Vector2i(1920, 1080)
	var camera: Camera3D = await _camera_in(size)
	var layout := Layout.new(8)
	camera.transform = layout.camera(Vector2(size), 0.0, 0.0, [2] as Array[int])
	var one: Array[Lot] = [layout.lots[2]]
	_frames(_seen(camera, one), _free(size, Vector2.ZERO), "lot 2 alone")
	var last: Array[Lot] = [layout.lots[7]]
	check(_seen(camera, last).position.x > size.x, "the last of 8 lots is off the screen")
