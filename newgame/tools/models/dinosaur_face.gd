## The dinosaur's glad face (dinosaur.gd), on both sides of its head: a round eye wide open under a small raised brow,
## a nostril, a rosy cheek and a long closed smile that curls up at its corner.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Carved := preload("res://tools/models/kit/carved_skin.gd")
const Bits := preload("res://tools/models/kit/carved_bits.gd")

const DARK := Color("#2B2233")
const MOUTH := Color("#8E2F3F")
const CHEEK := Color("#FF8FA6")
const NOSTRIL := Color("#1F6B3C")

## The head's middle, and its turn from the front toward its snout's side: 25 degrees short of a pure side view.
const HEAD_AT := Vector3(18.5, 34.0, 2.5)
const HEAD_TURN_RAD := 1.134
## Where the eye sits, as (toward the snout, up) on the head's side, how large it is and how deep it is set in.
const EYE_AT := Vector2(2.4, 2.4)
const EYE_RADIUS := 4.3
const EYE_SUNK := 1.6
## The big dark middle of the eye: (toward the snout, up) from the eye's own middle, its radius and its front face.
const PUPIL_AT := Vector2(0.9, -0.2)
const PUPIL_RADIUS := 2.9
const PUPIL_FRONT := 2.6


## Lays the face on the green skin, marked as the face so that it is painted last.
static func lay(m: Mesher, skin: Carved) -> void:
	m.face = true
	for side: float in [1.0, -1.0]:
		# A look at the head's side; "ahead" is the way to the snout along its x.
		var look := _look(side)
		var ahead := -side
		_eye(m, eye_place(skin, side), ahead)
		if not Mesher.tiny:
			_brow(m, skin, look, ahead)
		Bits.mark(m, on(skin, look, Vector2(ahead * 11.8, 0.4)), 0.8, NOSTRIL, 7)
		Bits.mark(m, on(skin, look, Vector2(ahead * -1.0, -2.4)), 1.6, CHEEK, 9)
		var smile := PackedVector3Array()
		for spot in smile_line():
			var at := on(skin, look, Vector2(ahead * spot.x, spot.y))
			smile.append(at.origin + at.basis.z * 0.45)
		m.rod(smile, 0.45, MOUTH, 4)
	m.face = false


## The smile as it is seen from the side, (toward the snout, up), from the snout's end to the mouth's corner.
static func smile_line() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		# A dip under the snout, then up: the corner stands higher than the front end.
		out.append(Vector2(lerpf(12.6, 1.8, t), lerpf(-3.4, -1.9, t * t) - 2.9 * sin(PI * t)))
	return out


## Where the eye of a side (1 or -1) stands on the green skin; side -1 is the one the front view sees.
static func eye_place(skin: Carved, side: float) -> Transform3D:
	var at := on(skin, _look(side), Vector2(-side * EYE_AT.x, EYE_AT.y))
	return Transform3D(at.basis, at.origin - at.basis.z * EYE_SUNK)


## Where a point of a look, (x, y) as the looker sees it, meets the skin.
static func on(skin: Carved, look: Transform3D, at: Vector2) -> Transform3D:
	return skin.touch(look * Vector3(at.x, at.y, 40.0), -look.basis.z)


static func _look(side: float) -> Transform3D:
	var head := Transform3D(Basis(Vector3.UP, HEAD_TURN_RAD), HEAD_AT)
	return head * Transform3D(Basis(Vector3.UP, PI / 2.0 * side), Vector3.ZERO)


## A round white eye wide open, with a big dark middle looking ahead and a large glint up front.
static func _eye(m: Mesher, place: Transform3D, ahead: float) -> void:
	m.place = place
	m.prism(Mesher.ring_points(Vector2.ZERO, EYE_RADIUS, 14), Vector3(-0.5, 2.1, 0.6), Color.WHITE)
	m.prism(Mesher.ring_points(Vector2(ahead * PUPIL_AT.x, PUPIL_AT.y), PUPIL_RADIUS, 12),
		Vector3(1.7, PUPIL_FRONT, 0.4), DARK)
	m.prism(Mesher.ring_points(Vector2(ahead * 1.9, 1.0), 1.2, 8), Vector3(2.4, 3.1, 0.2), Color.WHITE)
	m.prism(Mesher.ring_points(Vector2(ahead * 0.1, -1.4), 0.45, 6), Vector3(2.4, 3.0, 0.1), Color.WHITE)
	m.place = Transform3D.IDENTITY


## A short brow arched well clear of the eye: raised, as of someone who has just seen something nice.
static func _brow(m: Mesher, skin: Carved, look: Transform3D, ahead: float) -> void:
	var line := PackedVector3Array()
	for i in 5:
		var t := i / 4.0
		var spot := Vector2(ahead * (EYE_AT.x + lerpf(-2.0, 2.0, t)), EYE_AT.y + EYE_RADIUS + 1.1 + sin(PI * t))
		var at := on(skin, look, spot)
		line.append(at.origin + at.basis.z * 0.45)
	m.rod(line, 0.4, NOSTRIL, 4)
