## The eight faces on any animal: blush, mouth and eyes. A happy head laughs with arched eyes and an open mouth.
extends RefCounted

const Pen := preload("res://scripts/toys/head_picture_pen.gd")

const BLUSH := Color("#f07882")
const MOUTH_DARK := Color("#4a1f35")
const TONGUE := Color("#f58c8c")
const TONGUE_LINE := Color("#c75f6c")
const GOLD := Color("#ffd34d")
const LENS := Color("#2f2a4d")
## The eyes' height and their places; other animals have them at EYE_Y and EYE_X.
const EYE_Y := 70.0
const EYE_X := 14.0
const EYE_Y_OF: Dictionary[String, float] = {"dino": 68.0, "elephant": 67.0, "frog": 41.0}
## Apart enough for the elephant's trunk between them, and the frog's on its two bumps.
const EYE_X_OF: Dictionary[String, float] = {"elephant": 20.0, "frog": 26.0}
## The lowest point of the smile.
const MOUTH_Y := 99.0
const MOUTH_Y_OF: Dictionary[String, float] = {"frog": 93.0, "elephant": 109.0, "dino": 101.0}
## Half the smile's width, and the open mouth's two radii.
const SMILE_HALF := 11.0
const SMILE_HALF_OF: Dictionary[String, float] = {"frog": 18.0, "elephant": 9.0}
const OPEN := Vector2(15, 15)
const OPEN_OF: Dictionary[String, Vector2] = {"frog": Vector2(21, 18), "elephant": Vector2(13, 10)}


static func eye_places(animal: String) -> PackedVector2Array:
	var y: float = EYE_Y_OF.get(animal, EYE_Y)
	var x: float = EYE_X_OF.get(animal, EYE_X)
	return PackedVector2Array([Vector2(64 - x, y), Vector2(64 + x, y)])


static func blush(pen: Pen, animal: String, face: String) -> void:
	if face == "cool":
		return
	var y := 85.0 if animal == "frog" else eye_places(animal)[0].y + 14.0
	for x: float in [36.5, 91.5]:
		pen.oval(Vector2(x, y), Vector2(6.5, 4.2), BLUSH)


static func mouth(pen: Pen, animal: String, face: String, happy: bool) -> void:
	var low: float = MOUTH_Y_OF.get(animal, MOUTH_Y)
	pen.tag = &"mouth"
	if happy or face == "teeth" or face == "googly":
		_open(pen, animal, "tongue" if happy else face, low)
	elif face == "tongue":
		_tongue(pen, low)
	elif face == "cool":
		pen.line(PackedVector2Array([Vector2(54, low - 4), Vector2(59, low - 2.5), Vector2(65, low - 2.5),
			Vector2(70, low - 4.5), Vector2(74, low - 8)]), Pen.INK, 6.0)
	else:
		var half: float = SMILE_HALF_OF.get(animal, SMILE_HALF)
		pen.line(Pen.arc(Vector2(64, low - 7), Vector2(half, 7), 20, 160), Pen.INK, 6.0)
	pen.tag = &""


# The lower half of an oval with a flat top lip; `kind` is what shows inside it.
static func _open(pen: Pen, animal: String, kind: String, low: float) -> void:
	var size: Vector2 = OPEN_OF.get(animal, OPEN)
	var top := low - 7.0
	pen.outlined(Pen.arc(Vector2(64, top), size, 0, 180), MOUTH_DARK)
	if kind != "teeth":
		pen.polygon(Pen.tilted(Vector2(64, top + size.y - 4.5), Vector2(size.x * 0.56, 4.5), 0.0), TONGUE)
	if kind == "teeth":
		var half := size.x - 3.0
		pen.polygon(PackedVector2Array([Vector2(64 - half, top), Vector2(64 + half, top),
			Vector2(64 + half - 2.0, top + 6.5), Vector2(66 - half, top + 6.5)]), Pen.WHITE)
	elif kind == "googly":
		pen.polygon(PackedVector2Array([Vector2(57, top), Vector2(71, top), Vector2(71, top + 8),
			Vector2(57, top + 8)]), Pen.WHITE)
		pen.line(PackedVector2Array([Vector2(64, top), Vector2(64, top + 7)]), Pen.INK, 1.8)


static func _tongue(pen: Pen, low: float) -> void:
	pen.line(Pen.arc(Vector2(64, low - 9), Vector2(14, 8), 18, 162), Pen.INK, 6.0)
	pen.outlined(Pen.arc(Vector2(64, low - 1), Vector2(7.5, 10), 0, 180), TONGUE, 2.6)
	pen.line(PackedVector2Array([Vector2(64, low), Vector2(64, low + 4)]), TONGUE_LINE, 2.4)


static func eyes(pen: Pen, animal: String, face: String, happy: bool) -> void:
	var at := eye_places(animal)
	if animal == "frog":
		for place in at:
			pen.ringed(place, Vector2(17, 17), pen.color)
			pen.oval(place, Vector2(13, 13), Pen.WHITE)
	if face == "cool":
		_glasses(pen, at)
		return
	pen.tag = &"eye"
	if happy:
		for place in at:
			pen.line(Pen.arc(place + Vector2(0, 4), Vector2(9, 9), 190, 350), Pen.INK, 6.0)
	else:
		match face:
			"wink":
				_dot(pen, at[0])
				pen.line(Pen.arc(at[1] + Vector2(0, 4), Vector2(9, 8), 200, 340), Pen.INK, 5.5)
			"star":
				_star(pen, at[0])
				_star(pen, at[1])
			"googly":
				_googly(pen, at[0], Vector3(-3, 3.5, 11))
				_googly(pen, at[1], Vector3(2.5, -2.5, 9.5))
			"angel":
				_angel(pen, at[0], -1.0)
				_angel(pen, at[1], 1.0)
			_:
				_dot(pen, at[0])
				_dot(pen, at[1])
	pen.tag = &""


static func _dot(pen: Pen, at: Vector2) -> void:
	pen.oval(at, Vector2(6, 7.8), Pen.INK)
	pen.oval(at + Vector2(-1.9, -3), Vector2(2.5, 2.8), Pen.WHITE)


static func _star(pen: Pen, at: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var out := 12.0 if i % 2 == 0 else 6.2
		points.append(at + Vector2(sin(i * PI / 5.0), -cos(i * PI / 5.0)) * out)
	pen.outlined(points, GOLD, 2.6)


# `spec` is where the pupil looks, and the eyeball's radius.
static func _googly(pen: Pen, at: Vector2, spec: Vector3) -> void:
	pen.oval(at, Vector2.ONE * (spec.z + 2.8), Pen.INK)
	pen.oval(at, Vector2.ONE * spec.z, Pen.WHITE)
	var pupil := at + Vector2(spec.x, spec.y)
	pen.oval(pupil, Vector2.ONE * spec.z * 0.52, Pen.INK)
	pen.oval(pupil + Vector2(-1.5, -2), Vector2(1.7, 1.7), Pen.WHITE)


static func _angel(pen: Pen, at: Vector2, side: float) -> void:
	pen.oval(at, Vector2(8, 9.8), Pen.INK)
	pen.oval(at + Vector2(-2.6, -3.6), Vector2(3.2, 3.6), Pen.WHITE)
	pen.oval(at + Vector2(2.8, 3.6), Vector2(1.8, 2), Pen.WHITE)
	for q: float in [-4.0, 1.0]:
		pen.line(PackedVector2Array([at + Vector2(side * 6.5, q), at + Vector2(side * 12.5, q - 2.5)]), Pen.INK, 2.6)


static func _glasses(pen: Pen, at: PackedVector2Array) -> void:
	pen.line(PackedVector2Array([at[0] + Vector2(0, -4), at[1] + Vector2(0, -4)]), Pen.INK, 5.0)
	# The lenses alone count as the eyes; the bridge between them may pass behind a hat's stem.
	pen.tag = &"glasses"
	for place in at:
		pen.outlined(PackedVector2Array([place + Vector2(-12.5, -8), place + Vector2(12.5, -8),
			place + Vector2(11, 3), place + Vector2(6, 8), place + Vector2(-6, 8), place + Vector2(-11, 3)]), LENS, 2.8)
		pen.line(PackedVector2Array([place + Vector2(-7, -3.5), place + Vector2(-2, -3.5)]), Pen.WHITE, 3.0)
	pen.tag = &""
