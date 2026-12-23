## The phone zoom drawn: the real scene at 640 x 356. The plank puzzle's numbers are worked in test_shape_fit.gd: its
## board frame is (35, 38, 42, 22), its tray frame (77, 16.72, 44, 64.55), at 5.3958 px per unit, so on screen the
## board starts at (66.84, 118.66) and the tray runs from (293.47, 3.84) to (530.87, 352.16).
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
## Turned corners and 32-bit floats.
const SLACK := 0.05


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


## The field box of a mesh node's vertices (a turned piece's own box, not the box of its unturned box), and the
## screen box the camera shows it in.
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


func _controls(scene: Scene) -> Array[Rect2]:
	var radius := scene.pad.touch.stick_radius_px
	var out: Array[Rect2] = [Rect2(scene.pad.idle_at - Vector2.ONE * radius, Vector2.ONE * 2.0 * radius)]
	for control: Control in [scene.clock, scene.pad.grab, scene.pad.turn_ccw, scene.pad.turn_cw]:
		out.append(control.get_global_rect())
	return out


func _on_screen_and_clear(scene: Scene, safe: Rect2, what: String) -> void:
	var nodes: Array[MeshInstance3D] = [scene.view.board, scene.view.tray]
	nodes.append_array(scene.view.pieces)
	for node in nodes:
		var box := _screen_box(scene, node)
		check(safe.grow(NEAR).encloses(box), "%s: %s off screen at %s" % [what, node.name, box])
		var controls := _controls(scene)
		# The see-through stick may lie over the board; at rest it keeps off the tray and the pieces in it.
		if node == scene.view.board:
			controls.remove_at(0)
		for control in controls:
			check(not control.grow(-NEAR).intersects(box), "%s: %s under %s" % [what, box, control])


func _push(scene: Scene, move: Vector2, grab: bool = false) -> void:
	var controls := Controls.new()
	controls.move = move
	controls.grab = grab
	scene.game.step(0.1, controls)


func test_a_phone_draws_the_board_and_the_tray_of_the_puzzle() -> void:
	var scene: Scene = await _scene(PHONE, true)
	_plank(scene)
	_rect(_field_box(scene.view.board), Rect2(35, 38, 42, 22), "board plate")
	_rect(_field_box(scene.view.tray), Rect2(77, 16.72, 44, 64.55), "tray")
	_rect(_screen_box(scene, scene.view.board), Rect2(66.84, 118.66, 226.62, 118.71), "board on screen")
	_rect(_screen_box(scene, scene.view.tray), Rect2(293.47, 3.84, 237.41, 348.32), "tray on screen")


func test_house_car_and_windmill_are_on_screen_and_clear_of_controls() -> void:
	for id: String in ["house", "car", "windmill"]:
		var scene: Scene = await _scene(PHONE, true)
		scene.start(Loader.new().load_puzzle(id))
		_on_screen_and_clear(scene, Rect2(Vector2.ZERO, PHONE), id)
		var tray := _field_box(scene.view.tray)
		for piece in scene.view.pieces:
			check(tray.grow(SLACK).encloses(_field_box(piece)), "%s: %s outside %s" % [id, _field_box(piece), tray])
		unmount()


## The plank's board starts at 35, so the pointer starts 6 in, level with the board frame's middle, 38 + 11.
func test_the_pointer_starts_in_the_board_frame() -> void:
	var scene: Scene = await _scene(PHONE, true)
	_plank(scene)
	check(scene.game.board.pointer.distance_to(Vector2(41, 49)) < NEAR, "pointer %s" % scene.game.board.pointer)


## The frames together are x 35..121, y 16.72..81.27. The pointer keeps its radius, 2.6, inside them.
func test_the_pointer_stays_in_the_frames() -> void:
	var scene: Scene = await _scene(PHONE, true)
	_plank(scene)
	for i in 40:
		_push(scene, Vector2(-1, -1))
	check(scene.game.board.pointer.distance_to(Vector2(37.6, 19.32)) < NEAR, "top left %s" % scene.game.board.pointer)
	for i in 40:
		_push(scene, Vector2(1, 1))
	check(scene.game.board.pointer.distance_to(Vector2(118.4, 78.67)) < NEAR, "low right %s" % scene.game.board.pointer)


## A carried 40 x 20 plank stops with its outline at the frames' edges: its middle 20 and 10 inside.
func test_a_carried_piece_stays_in_the_frames() -> void:
	var scene: Scene = await _scene(PHONE, true)
	_plank(scene)
	var board := scene.game.board
	board.lies[0].pos = board.pointer
	_push(scene, Vector2.ZERO, true)
	eq(board.held, 0, "picked up")
	for i in 40:
		_push(scene, Vector2(-1, -1), true)
	check(board.lies[0].pos.distance_to(Vector2(55, 26.72)) < NEAR, "top left %s" % board.lies[0].pos)
	for i in 40:
		_push(scene, Vector2(1, 1), true)
	check(board.lies[0].pos.distance_to(Vector2(101, 71.27)) < NEAR, "low right %s" % board.lies[0].pos)


## (90, 49) is in the tray, though inside today's whole board (16..96). (68, 44) is on the board frame, 13 from the
## target (56, 49), past the snap reach of 11.18.
func test_a_drop_in_the_tray_is_not_wrong_and_one_on_the_board_is() -> void:
	for case: Array in [[Vector2(90, 49), Lie.State.LOOSE], [Vector2(68, 44), Lie.State.WRONG]]:
		var scene: Scene = await _scene(PHONE, true)
		_plank(scene)
		var board := scene.game.board
		board.held = 0
		board.lies[0].state = Lie.State.HELD
		board.lies[0].pos = case[0]
		_push(scene, Vector2.ZERO, true)
		eq(board.lies[0].state, case[1], "dropped at %s" % case[0])
		unmount()


func test_the_view_does_not_move_during_a_round() -> void:
	var scene: Scene = await _scene(PHONE, true)
	_plank(scene)
	var camera := scene.view.camera
	var want_position := camera.position
	var want_size := camera.size
	# 356 px of view at 5.3958 px per unit.
	check(absf(want_size - 65.977) < 0.1, "zoomed: %s" % want_size)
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
	var safe := Rect2(47, 0, 593, 356)
	scene.safe = safe
	scene._layout()
	await settle()
	_rect(_field_box(scene.view.board), Rect2(35, 38, 42, 22), "board plate")
	_rect(_field_box(scene.view.tray), Rect2(77, 16.72, 44, 64.55), "tray")
	_on_screen_and_clear(scene, safe, "notch")


## The camera at 1280 x 800 shows what it showed before the zoom: the whole board (16, 13, 80, 72) and tray
## (102, 13, 54, 72), and the pointer at (8, 49).
func test_a_tablet_keeps_the_whole_board_and_tray() -> void:
	var scene: Scene = await _scene(TABLET, false)
	_plank(scene)
	_rect(_field_box(scene.view.board), Rect2(16, 13, 80, 72), "board plate")
	_rect(_field_box(scene.view.tray), Rect2(102, 13, 54, 72), "tray")
	eq(scene.game.board.pointer, Vector2(8, 49), "pointer")
	# L1's band layout: u = 1280 * 390 / 844 = 591.47, so the field gets 800 - 0.3u - 3 * 0.02u = 587.07 px of height
	# for its 90 - 2.6 - 13 = 74.4 units: 7.891 px per unit (tighter than 8 across), 101.38 units of view.
	check(absf(scene.view.camera.size - 101.38) < 0.02, "camera size %s" % scene.view.camera.size)


func test_the_end_card_in_the_narrow_tray_is_readable() -> void:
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
