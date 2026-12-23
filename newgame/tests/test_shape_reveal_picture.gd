## No part, piece or burst leaves the picture, on a phone, a tablet and a TV, for every puzzle at every sampled time.
extends "res://tests/reveal_case.gd"

const Fit := preload("res://scripts/shape/shape_fit.gd")

## Width, height, is a phone.
const VIEWS: Array[Vector3i] = [Vector3i(956, 440, 1), Vector3i(1280, 800, 0), Vector3i(1920, 1080, 0)]
const STEP_S := 0.1
## A second past the ending's 6 s.
const STEPS := 70
## Under the camera at 100 units, with room to spare.
const MOST_HEIGHT := 80.0


func _view(row: Vector3i) -> Vector2:
	return Vector2(row.x, row.y)


func _layout(puzzle: Puzzle, row: Vector3i) -> Fit:
	return Fit.of(puzzle, _view(row), Rect2(Vector2.ZERO, _view(row)), row.z == 1)


## The part of the field the screen shows.
func _screen(puzzle: Puzzle, row: Vector3i) -> Rect2:
	var layout := _layout(puzzle, row).layout
	return Rect2(-layout.origin / layout.px_per_unit, _view(row) / layout.px_per_unit)


## The part of it left of where the end card stands.
func _open_field(puzzle: Puzzle, row: Vector3i) -> Rect2:
	var layout := _layout(puzzle, row).layout
	var out := _screen(puzzle, row)
	out.size.x = (layout.tray.position.x - layout.origin.x) / layout.px_per_unit - out.position.x
	return out


## The box, in field units and height, around every corner of every piece that shows.
func _pieces_box(reveal: Reveal) -> AABB:
	var out := AABB()
	var started := false
	for node in reveal.pieces:
		if not node.visible:
			continue
		var at := node.global_transform
		var mesh := node.mesh as ArrayMesh
		var corners: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for corner in corners:
			var p := at * corner
			out = out.expand(p) if started else AABB(p, Vector3.ZERO)
			started = true
	return out


## The same for the model, placing its corners as the toy shader does: the part's rows, then the sails' turn.
func _model_box(model: Windmill) -> AABB:
	var toy := model.get_node("Toy") as MeshInstance3D
	var arrays := (toy.mesh as ArrayMesh).surface_get_arrays(0)
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var parts: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var flags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var rows: PackedVector4Array = model.material.get_shader_parameter("rows")
	var winner: Vector4 = model.material.get_shader_parameter("winner")
	var hub: Vector3 = model.material.get_shader_parameter("hub")
	var axle: Vector3 = model.material.get_shader_parameter("axle")
	var sails: float = model.material.get_shader_parameter("sail_angle")
	var turn := Basis(axle.normalized(), sails)
	var places: Array[Transform3D] = []
	for i in 12:
		var a := rows[i * 3]
		var b := rows[i * 3 + 1]
		var c := rows[i * 3 + 2]
		places.append(Transform3D(Basis(Vector3(a.x, b.x, c.x), Vector3(a.y, b.y, c.y), Vector3(a.z, b.z, c.z)),
			Vector3(a.w, b.w, c.w)))
	var at := toy.global_transform
	var out := AABB()
	var started := false
	for i in corners.size():
		# The flag is drawn on the trophy only.
		if flags[i].x > 0.5 and winner.w < 0.5:
			continue
		var part := int(parts[i].x + 0.5)
		var p := places[part] * corners[i]
		if part >= 2 and part <= 6:
			p = hub + turn * (p - hub)
		p = at * p
		out = out.expand(p) if started else AABB(p, Vector3.ZERO)
		started = true
	return out


## The boxes of all sampled moments, each with its time.
func _boxes(reveal: Reveal) -> Array[Array]:
	var out: Array[Array] = []
	for i in STEPS + 1:
		var t := i * STEP_S
		reveal.pose(t)
		var shown := _pieces_box(reveal)
		if shown.size != Vector3.ZERO:
			out.append([t, "pieces", shown])
		if reveal.model != null and reveal.model.visible:
			out.append([t, "model", _model_box(reveal.model)])
	return out


## Reports the first moment a box leaves the picture, once for each view. The end card comes only after the ending.
func _check_inside(what: String, puzzle: Puzzle, boxes: Array[Array]) -> void:
	check(boxes.size() > STEPS / 2, what + " has moments to look at")
	for row in VIEWS:
		var bad := ""
		for moment in boxes:
			var at_s: float = moment[0]
			var open := _open_field(puzzle, row) if at_s >= Reveal.LENGTH_S - 0.01 else _screen(puzzle, row)
			var box: AABB = moment[2]
			var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
			if not open.grow(0.01).encloses(flat) or box.end.y > MOST_HEIGHT or box.position.y < -0.01:
				bad = "%s at %.1f: %s, height %.1f to %.1f, picture %s" % [moment[1], at_s, flat, box.position.y,
					box.end.y, open]
				break
		check(bad == "", "%s %dx%d: %s" % [what, row.x, row.y, bad])


func test_the_windmill_and_its_trophy_stay_in_the_picture() -> void:
	var puzzle := _puzzle("windmill")
	for trophy: Color in [Color(0, 0, 0, 0), Color("#e84393")]:
		var reveal := await _reveal(puzzle, _done(puzzle), true, trophy)
		check(reveal.model != null, "a model")
		_check_inside("windmill %s" % trophy.a, puzzle, _boxes(reveal))
		unmount()


func test_every_puzzle_without_a_model_stays_in_the_picture() -> void:
	for id in Loader.new().library_ids():
		var puzzle := _puzzle(id)
		var reveal := await _reveal(puzzle, _done(puzzle), false)
		_check_inside(id, puzzle, _boxes(reveal))
		unmount()


func test_the_bursts_open_inside_every_puzzles_picture() -> void:
	for id in Loader.new().library_ids():
		var puzzle := _puzzle(id)
		var reveal := await _reveal(puzzle, _done(puzzle), false)
		for row in VIEWS:
			reveal.frame(_view(row), _layout(puzzle, row).layout)
			var open := _open_field(puzzle, row)
			var places: PackedVector4Array = (reveal.fireworks.material_override as ShaderMaterial).get_shader_parameter(
				"place")
			var at := reveal.fireworks.burst_at()
			var size := reveal.fireworks.global_transform.basis.get_scale().x
			eq(at.size(), 3, "bursts")
			for n in at.size():
				# A ball's widest spark: 1.06 x its reach. The second one's ring, worked out in test_shape_fireworks, goes
				# 1.31 x left and 1.27 x right.
				var radius := places[n].w * 1.07 * size
				var box := Rect2(at[n].x - radius, at[n].z - radius, 2.0 * radius, 2.0 * radius)
				if n == 1:
					box.position.x = at[n].x - 1.31 * places[n].w * size
					box.size.x = 2.58 * places[n].w * size
				check(open.grow(0.01).encloses(box), "%s %dx%d burst %d: %s in %s" % [id, row.x, row.y, n, box, open])
			# A narrow picture makes the fireworks smaller in the world, but the zoom keeps them big on the screen: the
			# first ball, 38 units across at full size, stays at least a third of the screen's height.
			var across := 38.0 * size * _layout(puzzle, row).layout.px_per_unit
			check(across >= row.y / 3.0, "%s %dx%d: fireworks %.0f px across" % [id, row.x, row.y, across])
		unmount()
