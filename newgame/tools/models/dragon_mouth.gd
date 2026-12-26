## The dragon's mouth (dragon.gd): a small open smile with a dark rim all round the tongue, which lies inside it.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Carved := preload("res://tools/models/kit/carved_skin.gd")
const Face := preload("res://tools/models/kit/face_bits.gd")

## The corners as (half the width, height) on the head seen from the front, in model units.
const CORNER := Vector2(5.4, -3.5)
## How far the upper lip dips in the middle, and how far the mouth is open under it.
const LIP_SAG := 1.3
const DEEP := 3.3
## Steps from corner to corner and from the upper lip down; fewer in the light size.
const COLUMNS := 10
const LIGHT_COLUMNS := 8
const ROWS := 4
## The tongue: a low mound that rises from the lowest row, which stays dark. Its share of the half width, and where its
## foot and its crest lie as shares of the opening.
const TONGUE_HALF := 0.72
const TONGUE_FOOT := 0.74
const TONGUE_CREST := 0.32
const TONGUE_ROW := 2
## The paint lies this far over the skin, and the upper lip's radius.
const OVER := 0.42
const LIP := 0.34


## Lays the mouth on the skin, marked as the face so that it is painted last.
static func lay(m: Mesher, skin: Carved, head: Transform3D) -> void:
	var columns := LIGHT_COLUMNS if Mesher.small else COLUMNS
	var grid: Array[PackedVector3Array] = []
	for i in columns + 1:
		grid.append(_column(skin, head, lerpf(-1.0, 1.0, float(i) / columns)))
	var was := m.face
	m.face = true
	var upper := PackedVector3Array()
	for i in columns + 1:
		upper.append(grid[i][0])
	for i in columns:
		for k in ROWS:
			var paint := Face.TONGUE if k == TONGUE_ROW else Face.MOUTH
			m.quad([grid[i][k], grid[i + 1][k], grid[i + 1][k + 1], grid[i][k + 1]], head.origin, paint)
	m.rod(upper, LIP, Face.MOUTH.darkened(0.2), 4)
	m.face = was


## The points of one step from corner to corner (t from -1 to 1), from the upper lip down.
static func _column(skin: Carved, head: Transform3D, t: float) -> PackedVector3Array:
	var top := CORNER.y - (1.0 - t * t) * LIP_SAG
	var open := DEEP * sqrt(maxf(1.0 - t * t, 0.0))
	var mound := maxf(1.0 - pow(t / TONGUE_HALF, 2.0), 0.0)
	var tongue := lerpf(TONGUE_FOOT, TONGUE_CREST, mound)
	var out := PackedVector3Array()
	for share: float in [0.0, tongue * 0.5, tongue, TONGUE_FOOT, 1.0]:
		var at := Face.on(skin, head, Vector2(CORNER.x * t, top - open * share))
		out.append(at.origin + at.basis.z * OVER)
	return out
