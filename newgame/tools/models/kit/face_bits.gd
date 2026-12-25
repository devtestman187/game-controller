## A one-color animal's eyes and smile. The kit marks them as the face, which is painted after everything else.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Shapes := preload("res://tools/models/kit/carved_shapes.gd")

const WHITE := Color("#FFFFFF")
const DARK := Color("#2B2233")
const MOUTH := Color("#8E2F3F")
const TONGUE := Color("#FF7A8C")
## How far in front of the head's middle a look at the skin starts; past every animal's nose.
const LOOK_FROM := 40.0
## The smile's steps from corner to corner; fewer in the light size.
const SMILE_COLUMNS := 12
const LIGHT_SMILE_COLUMNS := 8


## The place on the skin that a look along the head's front meets, at this point seen from the front.
static func on(skin: Shapes, head: Transform3D, at: Vector2) -> Transform3D:
	return skin.touch(head * Vector3(at.x, at.y, LOOK_FROM), -head.basis.z)


## One eye: white, a colored ring, a big dark middle and two lights, all looking a little to the middle. at is its
## place on the skin, head the head's turn, side -1 or 1.
static func eye(m: Mesher, at: Transform3D, head: Basis, side: float, iris: Color) -> void:
	var z := (at.basis.z * 0.75 + head.z * 0.6).normalized()
	var x := head.y.cross(z).normalized()
	var place := Transform3D(Basis(x, z.cross(x), z), at.origin - z * 1.0)
	var was := m.face
	m.face = true
	_button(m, place, Vector3(4.4, 5.3, 2.2), WHITE, 20)
	var look := Vector3(-side * 0.5, 0.0, 0.0)
	_button(m, place.translated_local(look + Vector3(0, 0, 1.65)), Vector3(3.5, 4.3, 0.95), iris, 20)
	_button(m, place.translated_local(look + Vector3(0, 0, 2.05)), Vector3(2.65, 3.4, 0.7), DARK, 18)
	_button(m, place.translated_local(look + Vector3(0.95, 1.5, 2.4)), Vector3(1.15, 1.25, 0.45), WHITE, 12)
	_button(m, place.translated_local(look + Vector3(-0.9, -1.4, 2.45)), Vector3(0.55, 0.55, 0.35), WHITE, 8)
	m.face = was


## An open smile laid on the skin from corner to corner, deep down in the middle, with a tongue in it.
static func smile(m: Mesher, skin: Shapes, head: Transform3D, corner: Vector2, deep: float) -> void:
	var columns := LIGHT_SMILE_COLUMNS if Mesher.small else SMILE_COLUMNS
	var grid: Array[PackedVector3Array] = []
	var upper := PackedVector3Array()
	for i in columns + 1:
		var t := lerpf(-1.0, 1.0, float(i) / columns)
		var top := corner.y - (1.0 - t * t) * 1.7
		var open := deep * sqrt(maxf(1.0 - t * t * 1.5, 0.0))
		var column := PackedVector3Array()
		for k in 4:
			var at := on(skin, head, Vector2(corner.x * t, top - open * k / 3.0))
			column.append(at.origin + at.basis.z * 0.42)
		grid.append(column)
		upper.append(column[0])
	var was := m.face
	m.face = true
	for i in columns:
		for k in 3:
			var low := smoothstep(0.35, 0.8, 1.0 - absf(i + 0.5 - columns * 0.5) / (columns * 0.5))
			var paint := TONGUE if k == 2 and low > 0.3 else MOUTH
			m.quad([grid[i][k], grid[i + 1][k], grid[i + 1][k + 1], grid[i][k + 1]], head.origin, paint)
	m.rod(upper, 0.34, MOUTH.darkened(0.2), 5)
	m.face = was


## A smooth low dome of the given radii, its front along at's z.
static func _button(m: Mesher, at: Transform3D, radii: Vector3, color: Color, around: int) -> void:
	if Mesher.small:
		around = maxi(roundi(around * Mesher.LIGHT_SIDES), mini(around, Mesher.FEWEST_SIDES))
	var before := m.place
	m.place = before * at * Transform3D(Basis.from_scale(radii), Vector3.ZERO)
	var rings := 2
	for r in rings:
		for s in around:
			var p: Array[Vector3] = []
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var out := PI * 0.5 * (r + k.y) / rings
				var way := TAU * (s + k.x) / around
				p.append(Vector3(sin(out) * sin(way), sin(out) * cos(way), cos(out)))
			# The inmost ring's triangles end in the one point of the middle.
			if r > 0:
				m.smooth([p[0], p[1], p[2]], [p[0], p[1], p[2]], color)
			m.smooth([p[0], p[2], p[3]], [p[0], p[2], p[3]], color)
	m.place = before
