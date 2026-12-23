## The mesh every spark of the fireworks is drawn on: an octagon for the head and its halo, four thin arms for the
## glint and, drawn last, a narrow strip for the tail. A card as wide as the widest of these would shade mostly empty
## sky. The shader gives each part its size; here a corner only says which way it lies.
## UV2.x: the part. Head and arms: VERTEX.xy is the side (of the four), UV the way along that side. Tail: VERTEX.x is
## the side of the strip (-1, 1), VERTEX.y the row (1 at the spark, ROWS at the tail's end).
extends RefCounted

## The parts, as the shader numbers them.
enum Part {CORNER, FOOT, TIP, TAIL}

## Rows along the tail, so that it bends with the spark's path.
const ROWS := 6
const SIDES: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
## A side's boundary points, one after the other: corner, arm's foot, arm's foot, corner.
const EDGE: Array[int] = [Part.CORNER, Part.FOOT, Part.FOOT, Part.CORNER]
const EDGE_WAY: Array[float] = [-1.0, -1.0, 1.0, 1.0]


static func mesh() -> ArrayMesh:
	var at := PackedVector3Array([Vector3.ZERO])
	var across := PackedVector2Array([Vector2.ZERO])
	var parts := PackedVector2Array([Vector2(Part.CORNER, 0)])
	var index := PackedInt32Array()
	var rim := SIDES.size() * EDGE.size()
	for side in SIDES:
		for k in EDGE.size():
			at.append(Vector3(side.x, side.y, 0.0))
			across.append(side.orthogonal() * -EDGE_WAY[k])
			parts.append(Vector2(EDGE[k], 0))
	# The head: a fan from the middle, over the arms' feet too, so that each arm joins it along a shared edge.
	for i in rim:
		index.append_array([0, 1 + i, 1 + (i + 1) % rim])
	for s in SIDES.size():
		var foot := 1 + s * EDGE.size() + 1
		var tip := at.size()
		for way: float in [-1.0, 1.0]:
			at.append(Vector3(SIDES[s].x, SIDES[s].y, 0.0))
			across.append(SIDES[s].orthogonal() * -way)
			parts.append(Vector2(Part.TIP, 0))
		index.append_array([foot, tip, tip + 1, foot, tip + 1, foot + 1])
	var tail := at.size()
	for row in range(1, ROWS + 1):
		for side: float in [-1.0, 1.0]:
			at.append(Vector3(side, row, 0.0))
			across.append(Vector2.ZERO)
			parts.append(Vector2(Part.TAIL, 0))
	for r in ROWS - 1:
		var i := tail + 2 * r
		index.append_array([i, i + 1, i + 3, i, i + 3, i + 2])
	return _surface(at, across, parts, index)


static func _surface(at: PackedVector3Array, across: PackedVector2Array, parts: PackedVector2Array,
		index: PackedInt32Array) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_TEX_UV] = across
	arrays[Mesh.ARRAY_TEX_UV2] = parts
	arrays[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
