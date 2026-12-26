## The toy meshes and the fixed camera of Shape Race. Triangle counts by hand: a piece of n corners is 2n of wall,
## 2n of bevel and n - 2 of top; a circle has 24 corners. A plate (rounded block, 16 rim points) is 80; the tray adds
## four rim boxes of 12; the board adds 2 per outline side.
extends "res://tests/case.gd"

const Layout := preload("res://scripts/shape/shape_layout.gd")
const Models := preload("res://scripts/shape/shape_models.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")

const NEAR := 0.05
## The budget of the whole picture.
const MAX_TRIANGLES := 30000


func _triangles(mesh: Mesh) -> int:
	if mesh == null or mesh.get_surface_count() == 0:
		return 0
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return points.size() / 3


func _bounds(mesh: Mesh, want: AABB, what: String) -> void:
	var got := mesh.get_aabb()
	check(got.position.distance_to(want.position) < NEAR and got.size.distance_to(want.size) < NEAR,
		"%s bounds: got %s, want %s" % [what, got, want])


## The area of the faces lying flat at the piece's full height.
func _top_area(mesh: Mesh) -> float:
	if _triangles(mesh) == 0:
		return 0.0
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var area := 0.0
	for i in range(0, points.size(), 3):
		if [points[i].y, points[i + 1].y, points[i + 2].y].min() > Models.PIECE_HEIGHT - 0.001:
			area += (points[i + 1] - points[i]).cross(points[i + 2] - points[i]).length() / 2.0
	return area


func _polygon_piece(corners: PackedVector2Array) -> Piece:
	var piece := Piece.new()
	piece.outline = Outline.new(Outline.Kind.POLYGON, corners)
	piece.color = Color.RED
	return piece


func _view(id: String) -> View:
	var view := View.new()
	await mount(view, Vector2i(844, 390))
	view.show_puzzle(Loader.new().load_puzzle(id))
	view.fit(Vector2(844, 390), Layout.of(Vector2(844, 390), Rect2(0, 0, 844, 390)))
	return view


func test_a_concave_piece_is_filled_inside_its_outline_only() -> void:
	var corners := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 4), Vector2(4, 4),
		Vector2(4, 10), Vector2(0, 10)])
	var backwards := corners.duplicate()
	backwards.reverse()
	for order: PackedVector2Array in [corners, backwards]:
		var mesh := Models.piece_mesh(_polygon_piece(order), StandardMaterial3D.new())
		eq(_triangles(mesh), 28, "L triangles")
		# The top is the L drawn in by the bevel of 0.6: 8.8 * 2.8 + 2.8 * 6 = 41.44.
		check(absf(_top_area(mesh) - 41.44) < NEAR, "L top area %s" % _top_area(mesh))


func test_a_piece_is_a_low_shape_around_its_center() -> void:
	var house := Loader.new().load_puzzle("house")
	var walls := Models.piece_mesh(house.pieces[0], StandardMaterial3D.new())
	_bounds(walls, AABB(Vector3(-15, 0, -11), Vector3(30, 2, 22)), "walls 30 x 22")
	# (30 - 1.2) * (22 - 1.2) = 599.04.
	check(absf(_top_area(walls) - 599.04) < NEAR, "walls top %s" % _top_area(walls))
	var sun := Models.piece_mesh(house.pieces[3], StandardMaterial3D.new())
	_bounds(sun, AABB(Vector3(-7, 0, -7), Vector3(14, 2, 14)), "sun of radius 7")


func test_the_board_and_tray_plates_cover_their_places_in_the_field() -> void:
	var house := Loader.new().load_puzzle("house")
	# Board (16, 13) 80 x 72 and tray (102, 13) 54 x 72; 2 thick, the tray's rim 0.8 up.
	_bounds(Models.board_mesh(house, StandardMaterial3D.new()),
		AABB(Vector3(16, -2, 13), Vector3(80, 2.05, 72)), "board")
	_bounds(Models.tray_mesh(StandardMaterial3D.new()), AABB(Vector3(102, -2, 13), Vector3(54, 2.8, 72)), "tray")


func test_the_board_draws_every_target_outline() -> void:
	var house := Loader.new().load_puzzle("house")
	var mesh := Models.board_mesh(house, StandardMaterial3D.new())
	# 4 + 3 + 4 + 64 sides (a circle has 64 since the lines got finer): 80 + 150.
	eq(_triangles(mesh), 230, "house board")
	if _triangles(mesh) == 0:
		return
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# The sun sits at (66, 14) with radius 7: its line reaches board x 73, field x 16 + 73 = 89, within half a line.
	var farthest := 0.0
	for point in points:
		if point.y > 0.01 and point.z < 13.0 + 20.0:
			farthest = maxf(farthest, point.x)
	check(absf(farthest - 89.0) < 0.5, "the sun's outline ends at %s" % farthest)


func test_the_busiest_puzzle_stays_within_the_triangle_budget() -> void:
	# Board + 128 of tray + pieces. house 230 + 128 + 367; boat 138 + 128 + 129; windmill 406 + 128 + 793.
	var want: Dictionary[String, int] = {"house": 725, "boat": 395, "windmill": 1327}
	for id: String in want:
		var view: View = await _view(id)
		var total := _triangles(view.board.mesh) + _triangles(view.tray.mesh)
		for piece in view.pieces:
			total += _triangles(piece.mesh)
		eq(total, want[id], id + " triangles")
		check(total <= MAX_TRIANGLES, "%s over budget: %d" % [id, total])


func test_the_camera_shows_the_field_where_the_layout_says() -> void:
	var view: View = await _view("house")
	# At 844x390 one unit is 4.022857 px and the board starts at (120.9, 77.477).
	var want: Dictionary[Vector2, Vector2] = {
		Vector2(16, 13): Vector2(120.9, 77.477),
		Vector2(56, 49): Vector2(281.814, 222.3),
		Vector2(156, 85): Vector2(684.1, 367.123),
	}
	for field: Vector2 in want:
		for height: float in [0.0, 2.0]:
			var got := view.camera.unproject_position(View.world_at(field, height))
			check(got.distance_to(want[field]) < NEAR, "field %s shows at %s, want %s" % [field, got, want[field]])


func test_a_placed_piece_stands_at_its_field_point_turned_clockwise() -> void:
	var view: View = await _view("house")
	eq(view.pieces.size(), 4, "pieces")
	if view.pieces.size() != 4:
		return
	view.place_piece(0, Vector2(100, 40), 90.0)
	# A quarter turn clockwise on screen takes "right" to "down", which is +z.
	var tip := view.pieces[0].transform * Vector3(1, 0, 0)
	check(Vector2(tip.x, tip.z).distance_to(Vector2(100, 41)) < NEAR, "turned point %s" % tip)


func test_a_new_puzzle_shows_the_picture_with_later_pieces_on_top() -> void:
	var view: View = await _view("house")
	if view.pieces.size() != 4:
		check(false, "pieces: %d" % view.pieces.size())
		return
	# The door's target is (40, 55) on the board: field (56, 68). It lies over the walls.
	var door := view.pieces[2].position
	check(Vector2(door.x, door.z).distance_to(Vector2(56, 68)) < NEAR, "door at %s" % door)
	check(view.pieces[2].position.y > view.pieces[0].position.y, "door over walls")


func test_there_is_one_shadow_light_and_only_pieces_cast() -> void:
	var view: View = await _view("house")
	var suns := view.find_children("*", "DirectionalLight3D", true, false)
	eq(suns.size(), 1, "lights")
	if suns.size() == 1:
		check((suns[0] as DirectionalLight3D).shadow_enabled, "the light casts shadows")
	eq(view.camera.projection, Camera3D.PROJECTION_ORTHOGONAL, "camera")
	eq(view.board.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "board casts none")
	eq(view.tray.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "tray casts none")
	check(view.pieces.size() == 4, "pieces")
	for piece in view.pieces:
		eq(piece.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "piece casts")


func test_a_freed_view_leaves_no_node_behind() -> void:
	var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var view := View.new()
	view.show_puzzle(Loader.new().load_puzzle("house"))
	view.free()
	eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), before, "orphan nodes")


func test_a_second_puzzle_replaces_the_first() -> void:
	var view: View = await _view("house")
	view.show_puzzle(Loader.new().load_puzzle("boat"))
	eq(view.pieces.size(), 8, "boat pieces")
	await settle()
	eq(view.find_children("*", "MeshInstance3D", true, false).size(), 19,
		"board, tray, 8 pieces, their 8 shades and the shelf's marks")
