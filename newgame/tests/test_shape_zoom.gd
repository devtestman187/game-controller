## A round's picture drawn: the real scene at 640 x 356. u = 295.73 and the room is 3.84 px inside the screen all
## round, 632.31 by 348.31. For one 40 x 20 plank the picture is 42 x 22 at field (35, 38), and beside it a shelf of one
## cell, 57.80 px across with its wood, 5.38 off the board: (632.31 - 57.80 - 5.38) / 42 = 13.5507 px per unit. So on
## screen the board is 569.13 x 298.12 at (3.84, 28.94) and the shelf at (578.35, 3.84); in the field the shelf is
## 4.2656 square at (77.40, 36.15), and the whole screen is (34.72, 35.86) to (81.95, 62.13).
extends "res://tests/case.gd"

const Scene := preload("res://scripts/shape/shape_scene.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const Device := preload("res://scripts/shape/shape_device.gd")
const Readability := preload("res://tests/readability.gd")

const PHONE := Vector2i(640, 356)
const TABLET := Vector2i(1280, 800)
const NEAR := 0.3


func _scene(size: Vector2i, phone: bool) -> Scene:
	var scene: Scene = (load("res://scenes/shape.tscn") as PackedScene).instantiate()
	scene.phone = phone
	await mount(scene, size)
	scene.set_process(false)
	return scene


## One 40 x 20 piece that is never turned, at (40, 36): its picture is x 20..60, y 26..46.
func _plank(scene: Scene) -> void:
	scene.start(Loader.new().parse(JSON.stringify({"format": 1, "id": "x", "name": "X", "level": "easy",
		"pieces": [{"id": "plank", "shape": {"rect": [40, 20]}, "color": "blue", "at": [40, 36]}]}), "x"))


## The field box of a mesh node's vertices, and the screen box the camera shows it in.
func _field_box(node: MeshInstance3D) -> Rect2:
	var points: PackedVector3Array = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var first := node.global_transform * points[0]
	var out := Rect2(first.x, first.z, 0, 0)
	for point in points:
		var at := node.global_transform * point
		out = out.expand(Vector2(at.x, at.z))
	return out


func _screen_box(scene: Scene, node: MeshInstance3D) -> Rect2:
	var box := _field_box(node)
	var from := scene.view.camera.unproject_position(Vector3(box.position.x, 0, box.position.y))
	var to := scene.view.camera.unproject_position(Vector3(box.end.x, 0, box.end.y))
	return Rect2(from, to - from)


func _rect(got: Rect2, want: Rect2, what: String) -> void:
	check(got.position.distance_to(want.position) < NEAR and got.size.distance_to(want.size) < NEAR,
		"%s: got %s, want %s" % [what, got, want])


func _on_screen(scene: Scene, safe: Rect2, what: String) -> void:
	for node: MeshInstance3D in [scene.view.board, scene.view.tray]:
		var box := _screen_box(scene, node)
		check(safe.grow(NEAR).encloses(box), "%s: %s off screen at %s" % [what, node.name, box])


func _push(scene: Scene, move: Vector2, grab: bool = false) -> void:
	var controls := Controls.new()
	controls.move = move
	controls.grab = grab
	scene.game.step(0.1, controls)


func test_a_phone_draws_the_board_and_the_shelf_of_the_puzzle() -> void:
	var scene: Scene = await _scene(PHONE, true)
	_plank(scene)
	_rect(_field_box(scene.view.board), Rect2(35, 38, 42, 22), "board plate")
	_rect(_screen_box(scene, scene.view.board), Rect2(3.84, 28.94, 569.13, 298.12), "board on screen")
	_rect(_screen_box(scene, scene.view.tray), Rect2(578.35, 3.84, 57.80, 57.80), "shelf on screen")


func test_house_car_and_windmill_keep_board_and_shelf_on_screen() -> void:
	for id: String in ["house", "car", "windmill"]:
		var scene: Scene = await _scene(PHONE, true)
		scene.start(Loader.new().load_puzzle(id))
		_on_screen(scene, Rect2(Vector2.ZERO, PHONE), id)
		unmount()


## The pointer starts 6 in from the board frame's left, level with its middle, 38 + 11.
func test_the_pointer_starts_in_the_board_frame() -> void:
	var scene: Scene = await _scene(PHONE, true)
	_plank(scene)
	check(scene.game.board.pointer.distance_to(Vector2(41, 49)) < NEAR, "pointer %s" % scene.game.board.pointer)


## The pointer keeps its radius, 2.6, inside the screen.
func test_the_pointer_stays_on_the_screen() -> void:
	var scene: Scene = await _scene(PHONE, true)
	_plank(scene)
	for i in 60:
		_push(scene, Vector2(-1, -1))
	check(scene.game.board.pointer.distance_to(Vector2(37.32, 38.46)) < NEAR, "top left %s" % scene.game.board.pointer)
	for i in 60:
		_push(scene, Vector2(1, 1))
	check(scene.game.board.pointer.distance_to(Vector2(79.35, 59.53)) < NEAR, "low right %s" % scene.game.board.pointer)


## A carried 40 x 20 plank stops with its outline at the screen's edges: its middle 20 and 10 inside.
func test_a_carried_piece_stays_on_the_screen() -> void:
	var scene: Scene = await _scene(PHONE, true)
	_plank(scene)
	var board := scene.game.board
	board.lies[0].state = Lie.State.LOOSE
	board.lies[0].pos = board.pointer
	_push(scene, Vector2.ZERO, true)
	eq(board.held, 0, "picked up")
	for i in 60:
		_push(scene, Vector2(-1, -1), true)
	check(board.lies[0].pos.distance_to(Vector2(54.72, 45.86)) < NEAR, "top left %s" % board.lies[0].pos)
	for i in 60:
		_push(scene, Vector2(1, 1), true)
	check(board.lies[0].pos.distance_to(Vector2(61.95, 52.13)) < NEAR, "low right %s" % board.lies[0].pos)


## Two 10 x 10 squares, with targets at field (36, 49) and (76, 49): the picture is (30, 43) 52 x 12, so the screen is
## 10.945 px per unit, the field (29.65, 32.74) to (88.12, 65.27) and the shelf (82.49, 33.09) 5.28 wide.
func _pair(scene: Scene) -> void:
	var piece := '{"id": "p%d", "shape": {"rect": [10, 10]}, "color": "blue", "at": [%d, 36]}'
	scene.start(Loader.new().parse('{"format": 1, "id": "y", "name": "Y", "level": "easy", "pieces": [%s, %s]}'
		% [piece % [0, 20], piece % [1, 60]], "y"))


## (83, 38) is over the shelf; (60, 60) is below the board frame, which ends at y 55; (50, 49) is on it, 14 and 26 from
## the targets.
func test_a_drop_goes_back_to_the_shelf_lies_beside_or_is_wrong_on_the_board() -> void:
	for case: Array in [[Vector2(83, 38), Lie.State.ON_SHELF], [Vector2(60, 60), Lie.State.LOOSE],
			[Vector2(50, 49), Lie.State.WRONG]]:
		var scene: Scene = await _scene(PHONE, true)
		_pair(scene)
		var board := scene.game.board
		board.held = 0
		board.lies[0].state = Lie.State.HELD
		board.lies[0].pos = case[0]
		_push(scene, Vector2.ZERO, true)
		eq(board.lies[0].state, case[1], "dropped at %s" % case[0])
		unmount()


func test_the_view_does_not_move_during_a_round() -> void:
	var scene: Scene = await _scene(PHONE, true)
	_pair(scene)
	var camera := scene.view.camera
	var want_position := camera.position
	var want_size := camera.size
	# 356 px of view at 10.945 px per unit.
	check(absf(want_size - 32.53) < 0.05, "zoomed: %s" % want_size)
	for i in 30:
		scene._process(0.0625)
		_push(scene, Vector2(1, -1), i % 2 == 0)
		scene.show_state()
	eq(camera.position, want_position, "camera place")
	eq(camera.size, want_size, "camera size")


## A notch that appears mid-round moves and shrinks the picture, but the frames the pieces lie in stay.
func test_a_new_safe_area_keeps_the_rounds_frames() -> void:
	var scene: Scene = await _scene(PHONE, true)
	_plank(scene)
	var shelf := _field_box(scene.view.tray)
	var safe := Rect2(47, 0, 593, 356)
	scene.safe = safe
	scene._layout()
	await settle()
	_rect(_field_box(scene.view.board), Rect2(35, 38, 42, 22), "board plate")
	_rect(_field_box(scene.view.tray), shelf, "shelf")
	_on_screen(scene, safe, "notch")


## A tablet too: u = 591.47, the room 1264.62 wide. Its one cell is the floor, 48 / 360 * 800 = 106.67 (74 of 440 of u
## is only 99.47), so the shelf is 106.67 + 2 * 8.07 = 122.8 wide, 10.75 off the board: (1264.62 - 122.8 - 10.75) / 42
## = 26.93 px per unit, 800 px of view being 29.71 units.
func test_a_tablet_takes_the_shelf_at_the_right_too() -> void:
	var scene: Scene = await _scene(TABLET, false)
	_plank(scene)
	_rect(_field_box(scene.view.board), Rect2(35, 38, 42, 22), "board plate")
	check(_field_box(scene.view.tray).position.x > 77.0, "shelf %s" % _field_box(scene.view.tray))
	eq(scene.game.board.pointer, Vector2(41, 49), "pointer")
	check(absf(scene.view.camera.size - 29.71) < 0.02, "camera size %s" % scene.view.camera.size)


func test_the_end_card_at_the_shelf_is_readable() -> void:
	for id: String in ["house", "car", "windmill"]:
		var scene: Scene = await _scene(PHONE, true)
		scene.start(Loader.new().load_puzzle(id))
		scene.game.time_left_s = 0.05
		scene._process(0.0625)
		await settle()
		var result := Readability.check(scene, Vector2(PHONE))
		eq(result.faults, [] as Array[String], "%s faults" % id)
		eq(result.seen, 4, "%s texts" % id)
		unmount()


## Today's app: a tablet's shorter side is at least 600 dp, and a dp is 1/160 inch.
func test_a_phone_is_a_mobile_screen_under_600_dp_that_is_no_tv() -> void:
	# 1080 px at 420 dpi is 411 dp; 1600 at 320 is 800 dp; 1200 at 320 is 600, and 1198 is 599.
	eq(Device.is_phone(Vector2(2400, 1080), 420, true, false), true, "phone")
	eq(Device.is_phone(Vector2(1080, 2400), 420, true, false), true, "phone held upright")
	eq(Device.is_phone(Vector2(2560, 1600), 320, true, false), false, "tablet")
	eq(Device.is_phone(Vector2(1920, 1200), 320, true, false), false, "600 dp")
	eq(Device.is_phone(Vector2(1920, 1198), 320, true, false), true, "599 dp")
	eq(Device.is_phone(Vector2(1920, 1080), 320, true, true), false, "a TV is 540 dp high")
	eq(Device.is_phone(Vector2(844, 390), 160, false, false), false, "a PC window")
	eq(Device.is_phone(Vector2(2400, 1080), 0, true, false), false, "no dpi known")
