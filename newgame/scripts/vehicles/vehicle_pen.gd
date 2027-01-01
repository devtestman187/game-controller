## The shapes the vehicles' bodies are made of, beside the Mesher's own. Nose toward -Z, as the race's cars.
extends "res://scripts/models.gd".Mesher

const METAL := Color("#c9ced6")
const CREAM := Color("#fff1d6")
const DARK := Color("#333333")
## The lightning bolt and the flame's middle: light on the dark, in every color set.
const YELLOW := Color("#ffe03a")
const ORANGE := Color("#ff8a1c")
## The lights a part can give off itself, by texel: none, then the flame's two. Lit by the sun a part facing backward
## looks brown; with its own light it is the same bright color in both renderers.
const LIGHTS: Array[Color] = [Color.BLACK, YELLOW, ORANGE]

## A face looks straight down when its normals' share of "down" is over this: a tilt of up to 8 degrees.
const UNDER := 0.99
## Twice a triangle's area, squared, under which it has none, in units to the fourth.
const NO_AREA := 1e-10

## Where a plain material keeps its lit copy.
const GLOWING := &"glowing"

## For a picture that joins the body to other parts under one plain material: a lit part is then painted its light's
## color, as that material reads no light.
var painted_light := false
## Each corner's texel of LIGHTS; empty for a body that gives none.
var _uvs := PackedVector2Array()


## Makes everything added since there were `from` triangles give LIGHTS[light] itself. Draw it in black, or the sun's
## light adds to it.
func light_since(from: int, light: int) -> void:
	if painted_light:
		for i in range(from * 3, _points.size()):
			_colors[i] = LIGHTS[light]
		return
	var had := _uvs.size()
	_uvs.resize(_points.size())
	# Corners from before this part, and added since the part before, give none.
	for i in range(had, _points.size()):
		_uvs[i] = Vector2(0.5 / LIGHTS.size(), 0.5)
	for i in range(from * 3, _points.size()):
		_uvs[i] = Vector2((light + 0.5) / LIGHTS.size(), 0.5)


## Takes out what is never seen, as the race's triangles are few: the faces that look straight down (every camera is
## above the cars) and the ones with no area, at a ball's two ends.
func _drop_unseen() -> void:
	var kept := 0
	for i in range(0, _points.size(), 3):
		if maxf(maxf(_normals[i].y, _normals[i + 1].y), _normals[i + 2].y) < -UNDER:
			continue
		if (_points[i + 1] - _points[i]).cross(_points[i + 2] - _points[i]).length_squared() < NO_AREA:
			continue
		if kept != i:
			_move(i, kept)
		kept += 3
	_end_at(kept)


# Puts the triangle whose first corner is `from` where the one at `to` was.
func _move(from: int, to: int) -> void:
	for c in 3:
		_points[to + c] = _points[from + c]
		_normals[to + c] = _normals[from + c]
		_colors[to + c] = _colors[from + c]
		if not _uvs.is_empty():
			_uvs[to + c] = _uvs[from + c]


func _end_at(corners: int) -> void:
	_points.resize(corners)
	_normals.resize(corners)
	_colors.resize(corners)
	if not _uvs.is_empty():
		_uvs.resize(corners)


## Takes out the flat end facing `way` among the triangles added since there were `from`: an end that lies inside
## another part. Only for parts added before any lit one.
func drop_end(from: int, way: Vector3) -> void:
	var kept := from * 3
	for i in range(from * 3, _points.size(), 3):
		if minf(minf(_normals[i].dot(way), _normals[i + 1].dot(way)), _normals[i + 2].dot(way)) > UNDER:
			continue
		if kept != i:
			_move(i, kept)
		kept += 3
	_end_at(kept)


## The Mesher's one surface; one with lit parts wears a copy of the material that reads their light.
func mesh(material: Material) -> ArrayMesh:
	if not _uvs.is_empty():
		light_since(triangles(), 0)
	_drop_unseen()
	if _uvs.is_empty():
		return super(material)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, _glowing(material as StandardMaterial3D))
	return out


## The plain material's copy that reads the lights: one for all that wear it, so that its shader is made once and can
## be drawn ahead. It is kept on the plain material and goes with it.
static func _glowing(plain: StandardMaterial3D) -> StandardMaterial3D:
	if plain.has_meta(GLOWING):
		return plain.get_meta(GLOWING)
	var image := Image.create_empty(LIGHTS.size(), 1, false, Image.FORMAT_RGB8)
	for i in LIGHTS.size():
		image.set_pixel(i, 0, LIGHTS[i])
	var out: StandardMaterial3D = plain.duplicate()
	out.emission_enabled = true
	out.emission = Color.BLACK
	out.emission_texture = ImageTexture.create_from_image(image)
	out.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	plain.set_meta(GLOWING, out)
	return out


## A round bar from one point to another; radii is (at `from`, at `to`).
func rod(from: Vector3, to: Vector3, radii: Vector2, color: Color, sides := 6) -> void:
	var way := to - from
	cylinder(from + way * 0.5, Vector3(radii.x, radii.y, way.length()), color, sides,
		Basis(Quaternion(Vector3.UP, way.normalized())))


## A flat round face across the z axis, looking along `out_z`: for a part whose side nobody sees.
func face(center: Vector3, radius: float, color: Color, out_z: float, sides := 8) -> void:
	var ring := PackedVector3Array()
	for i in sides:
		ring.append(center + Vector3(sin(TAU * i / sides), cos(TAU * i / sides), 0) * radius)
	for i in range(1, sides - 1):
		flat(ring[0], ring[i], ring[i + 1], color, Vector3(0, 0, out_z))


## A slab between two flat outlines with as many corners each, given around in order. With `under` off its lower face
## is left out, as it is never seen.
func slab(low: PackedVector3Array, high: PackedVector3Array, color: Color, under := false) -> void:
	var middle := Vector3.ZERO
	for p in low:
		middle += p
	for p in high:
		middle += p
	middle /= low.size() * 2
	var n := low.size()
	for i in n:
		var j := (i + 1) % n
		var out := (low[i] + low[j] + high[i] + high[j]) / 4.0 - middle
		var side := (low[j] - low[i]).cross(high[i] - low[i]).normalized()
		if side.dot(out) < 0.0:
			side = -side
		quad([low[i], low[j], high[j], high[i]], color, side)
	var up := (high[1] - high[0]).cross(high[2] - high[0]).normalized()
	if up.dot(high[0] - low[0]) < 0.0:
		up = -up
	for i in range(1, n - 1):
		flat(high[0], high[i], high[i + 1], color, up)
		if under:
			flat(low[0], low[i], low[i + 1], color, -up)


## A tapered box along z: each end is (z, half width, low y, high y). `under` adds its lower face.
func taper(front: Vector4, back: Vector4, color: Color, under := true) -> void:
	slab([Vector3(-front.y, front.z, front.x), Vector3(front.y, front.z, front.x),
		Vector3(back.y, back.z, back.x), Vector3(-back.y, back.z, back.x)],
		[Vector3(-front.y, front.w, front.x), Vector3(front.y, front.w, front.x),
		Vector3(back.y, back.w, back.x), Vector3(-back.y, back.w, back.x)], color, under)


## A mudguard: an arc of flat pieces over a wheel whose axle is at `hub`; reach is (radius, width), arc_deg where it
## starts and ends from straight up, cut into `pieces`.
func guard(hub: Vector3, reach: Vector2, arc_deg: Vector2, color: Color, pieces := 3) -> void:
	var step := deg_to_rad(arc_deg.y - arc_deg.x) / pieces
	for i in pieces:
		var a := deg_to_rad(arc_deg.x) + step * (i + 0.5)
		var at := hub + Vector3(0, cos(a), sin(a)) * reach.x
		box(at, Vector3(reach.y, 0.14, reach.x * step * 1.12), color, Basis(Vector3.RIGHT, a))


## A lightning bolt's outline as three convex pieces, its tip toward +y.
static func bolt_outline() -> Array[PackedVector2Array]:
	return [
		PackedVector2Array([Vector2(-0.06, -0.76), Vector2(0.46, -0.76), Vector2(0.06, -0.14), Vector2(-0.46, 0.14)]),
		PackedVector2Array([Vector2(-0.46, 0.14), Vector2(0.06, -0.14), Vector2(0.46, -0.14), Vector2(-0.04, 0.14)]),
		PackedVector2Array([Vector2(-0.04, 0.14), Vector2(0.46, -0.14), Vector2(-0.26, 0.78)])]


## A lightning bolt in three convex slabs lying on a surface: `turn`'s Y is the way it faces, its Z the way the tip
## points.
func bolt(at: Vector3, turn: Basis, size: float) -> void:
	for piece in bolt_outline():
		var low := PackedVector3Array()
		var high := PackedVector3Array()
		for p in piece:
			low.append(at + turn * (Vector3(p.x, -0.04, p.y) * size))
			high.append(at + turn * (Vector3(p.x, 0.06, p.y) * size))
		slab(low, high, YELLOW)
