## What the tests of "nothing leaves the picture" share: the screens, and the boxes around all that shows at every
## sampled moment of an ending.
extends "res://tests/reveal_case.gd"

const Fit := preload("res://scripts/shape/shape_fit.gd")
const Closer := preload("res://scripts/shape/shape_closer.gd")

## Width, height, is a phone.
const VIEWS: Array[Vector3i] = [Vector3i(956, 440, 1), Vector3i(1280, 800, 0), Vector3i(1920, 1080, 0)]
const STEP_S := 0.1
## A second past the ending's 6 s.
const STEPS := 70
## A part smaller than this against its full size has not grown yet: under half a px on a TV.
const SPECK := 0.01
## Half a px of a phone, in field units: what nobody sees at the edge.
const HALF_PX := 0.05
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


## What the camera shows at this moment: on the way from the round's view to the closest, where the board's plate fills
## 92 percent of the screen and stands in its middle. Beside a shelf the closest can show more than the round's view.
func _seen(puzzle: Puzzle, row: Vector3i, t_s: float) -> Rect2:
	var home := _screen(puzzle, row)
	var view := _view(row)
	var board := _layout(puzzle, row).board_frame
	var px := 0.92 * minf(view.x / board.size.x, view.y / board.size.y)
	var close := Rect2(board.get_center() - view / 2.0 / px, view / px)
	var weight := Closer.weight_at(t_s)
	return Rect2(home.position.lerp(close.position, weight), home.size.lerp(close.size, weight))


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


## The same for the model, placing its corners as the toy shader does: the part's rows, then the turn of those that
## spin. Parts that are still a speck are left out.
func _model_box(model: ToyModel) -> AABB:
	var toy := model.get_node("Toy") as MeshInstance3D
	var arrays := (toy.mesh as ArrayMesh).surface_get_arrays(0)
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var parts: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var flags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var rows: PackedVector4Array = model.material.get_shader_parameter("rows")
	var winner: Vector4 = model.material.get_shader_parameter("winner")
	var hub: Vector3 = model.material.get_shader_parameter("hub")
	var axle: Vector3 = model.material.get_shader_parameter("axle")
	var spun: float = model.material.get_shader_parameter("sail_angle")
	var spins: int = model.material.get_shader_parameter("spin_parts")
	var turn := Basis(axle.normalized(), spun)
	var places: Array[Transform3D] = []
	for i in rows.size() / 3:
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
		if places[part].basis.x.length() < SPECK:
			continue
		var p := places[part] * corners[i]
		if (spins >> part) & 1 == 1:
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
		var toy := _model_box(reveal.model) if reveal.model != null and reveal.model.visible else AABB()
		if toy.size != Vector3.ZERO:
			out.append([t, "model", toy])
	return out


## A finished model on each screen, kept as the game keeps it on a screen alone (shape_scene.gd): in what both the
## round's view and the closest one show.
func _check_model_inside(what: String, puzzle: Puzzle, reveal: Reveal) -> void:
	for row in VIEWS:
		reveal.keep_in(_screen(puzzle, row).intersection(_seen(puzzle, row, Reveal.LENGTH_S / 2.0)))
		_check_inside(what, puzzle, _boxes(reveal), [row])


## Reports the first moment a box leaves the picture, once for each view. The end card comes only after the ending.
func _check_inside(what: String, puzzle: Puzzle, boxes: Array[Array], views: Array[Vector3i] = VIEWS) -> void:
	check(boxes.size() > STEPS / 2, what + " has moments to look at")
	for row in views:
		var bad := ""
		for moment in boxes:
			var at_s: float = moment[0]
			var open := _open_field(puzzle, row) if at_s >= Reveal.LENGTH_S - 0.01 else _seen(puzzle, row, at_s)
			var box: AABB = moment[2]
			var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
			if not open.grow(HALF_PX).encloses(flat) or box.end.y > MOST_HEIGHT or box.position.y < -0.01:
				bad = "%s at %.1f: %s, height %.1f to %.1f, picture %s" % [moment[1], at_s, flat, box.position.y,
					box.end.y, open]
				break
		check(bad == "", "%s %dx%d: %s" % [what, row.x, row.y, bad])
