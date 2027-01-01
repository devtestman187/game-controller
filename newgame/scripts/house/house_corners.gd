## A Mesher whose corners also say how they move: each has a mark and a spin (house_motion.gd), which house_paint.gdshader
## reads. Corners made elsewhere are taken in as whole arrays.
extends "res://scripts/models.gd".Mesher

## Each corner's mark, as far as one was set; the rest rest.
var _marks := PackedVector2Array()
## Each corner's spin, 4 bytes, as far as one was set; what does not turn has zeros.
var _spins := PackedByteArray()


## Corners made elsewhere (house_prizes.gd), arrays in ArrayMesh's layout with three corners a triangle, moved and
## scaled by `place`. It must not turn them: their normals are taken as they are. `marks` and `spins` say how they
## move; without them the arrays' own are kept.
func add_corners(arrays: Array, place: Transform3D, marks := PackedVector2Array(),
		spins := PackedByteArray()) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var kept: Variant = arrays[Mesh.ARRAY_TEX_UV2]
	if marks.is_empty() and kept != null:
		marks = kept
	var turning: Variant = arrays[Mesh.ARRAY_CUSTOM0]
	if spins.is_empty() and turning != null:
		spins = turning
	if not marks.is_empty():
		_marks.resize(_points.size())
		_marks.append_array(marks)
	if not spins.is_empty():
		_pad_spins(_points.size())
		_spins.append_array(spins)
	_points.append_array(place * points)
	_normals.append_array(normals)
	_colors.append_array(colors)


## The mesher's surface with the marks and the spins.
func mesh(material: Material) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface(), [], {},
		Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	out.surface_set_material(0, material)
	return out


## What mesh() is made of, in ArrayMesh's layout, for add_corners(): so no mesh is read back from the graphics card.
func surface() -> Array:
	_marks.resize(_points.size())
	_pad_spins(_points.size())
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = _points
	out[Mesh.ARRAY_NORMAL] = _normals
	out[Mesh.ARRAY_COLOR] = _colors
	out[Mesh.ARRAY_TEX_UV2] = _marks
	out[Mesh.ARRAY_CUSTOM0] = _spins
	return out


## Gives every corner this mark, over what it had (house_pale.gdshader reads its own marks).
func mark(value: Vector2) -> void:
	_marks.resize(_points.size())
	_marks.fill(value)


# Zeros for the corners up to `corners` that were given no spin.
func _pad_spins(corners: int) -> void:
	var missing := PackedByteArray()
	missing.resize(corners * 4 - _spins.size())
	missing.fill(0)
	_spins.append_array(missing)
