## A player's head in few triangles, for the toys on trophies, seen small and from the front: animal, face and hat in
## the shapes and colors of the large ones, flat where that reads the same. In units of a head of radius 1 round its
## middle, the face toward +Z.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Angel := preload("res://scripts/toys/angel.gd")

## Corners round the skull and its rings.
const SKULL_DETAIL := Vector2i(8, 4)
## How far the flat things of the face lie over the skull, so that the skull does not cut them.
const OVER_SKIN := 0.07
## How far back the ears, manes and spikes stand, behind the face.
const BEHIND := -0.2
const EYE := Vector2(0.37, 0.14)


static func add(m: Models.Mesher, look: PlayerLook) -> void:
	var color := look.ink()
	m.ball(Vector3.ZERO, SpeedCars.SKULL, color.lightened(HeadMesh.PALER), SKULL_DETAIL)
	_animal(m, look.animal, color)
	_face(m, look.animal, look.face, color)
	# A frog's bow goes behind its eyes.
	_hat(m, color.darkened(HeadMesh.DEEPER), look.hat, 0.15 if look.animal == "frog" else 0.55)
	if look.face == "angel":
		_angel(m, look.animal == "bunny" or look.hat == "party")


static func _animal(m: Models.Mesher, animal: String, color: Color) -> void:
	var deep := color.darkened(HeadMesh.DEEPER)
	var pale := color.lightened(HeadMesh.PALEST)
	match animal:
		"bear":
			for x: float in [-0.82, 0.82]:
				_disc(m, Vector3(x, 0.78, BEHIND), Vector2(0.4, 0.42), deep, 8)
				_disc(m, Vector3(x, 0.8, BEHIND + 0.04), Vector2(0.2, 0.22), pale, 6)
		"cat":
			_cat(m, deep)
		"bunny":
			for x: float in [-0.45, 0.45]:
				_disc(m, Vector3(x, 1.3, BEHIND), Vector2(0.27, 0.68), deep, 8)
				_disc(m, Vector3(x, 1.3, BEHIND + 0.04), Vector2(0.12, 0.46), HeadMesh.PINK, 6)
		"dog":
			for x: float in [-1.0, 1.0]:
				_shape(m, [Vector2(x * 0.62, 0.82), Vector2(x * 1.05, 0.66), Vector2(x * 1.34, -0.34),
					Vector2(x * 1.1, -0.62), Vector2(x * 0.82, -0.4), Vector2(x * 0.72, 0.4)], 0.45, deep)
		"frog":
			for x: float in [-0.52, 0.52]:
				_disc(m, Vector3(x, 0.92, 0.3), Vector2.ONE * 0.4, deep, 8)
		"elephant":
			_elephant(m, color)
		"lion":
			_mane(m, deep)
		"dino":
			_spikes(m, deep)
	if animal in ["cat", "bunny"]:
		_nose(m, HeadMesh.PINK)
	elif animal in ["bear", "dog", "lion", "dino"]:
		_snout(m, pale)


static func _cat(m: Models.Mesher, deep: Color) -> void:
	for x: float in [-1.0, 1.0]:
		_shape(m, [Vector2(x * 0.95, 0.3), Vector2(x * 0.8, 1.42), Vector2(x * 0.18, 0.92)], BEHIND, deep)
		_shape(m, [Vector2(x * 0.78, 0.8), Vector2(x * 0.73, 1.18), Vector2(x * 0.45, 0.95)], BEHIND + 0.3,
			HeadMesh.PINK)


static func _elephant(m: Models.Mesher, color: Color) -> void:
	for x: float in [-1.08, 1.08]:
		_disc(m, Vector3(x, 0.05, BEHIND), Vector2(0.5, 0.64), color.darkened(HeadMesh.DEEPER), 8)
		_disc(m, Vector3(x * 1.05, 0.05, BEHIND + 0.04), Vector2(0.28, 0.42), color.lightened(HeadMesh.PALEST), 6)
	var trunk: Array[Vector2] = [Vector2(0, 0.14), Vector2(0, -0.32), Vector2(0.3, -0.4)]
	for i in trunk.size() - 1:
		_stroke(m, Vector3(trunk[i].x, trunk[i].y, 1.1), trunk[i + 1], 0.3 - 0.06 * i, color.darkened(0.08))


static func _mane(m: Models.Mesher, deep: Color) -> void:
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var tip := Vector2.from_angle((a + b) * 0.5) * 1.42
		_shape(m, [Vector2.from_angle(a) * 1.12, tip, Vector2.from_angle(b) * 1.12, Vector2.ZERO], BEHIND, deep)


static func _spikes(m: Models.Mesher, deep: Color) -> void:
	for i in 5:
		var out := Vector2.UP.rotated((i - 2) * 0.55) * Vector2(1, -1)
		var along := out.orthogonal() * 0.26
		_shape(m, [out * 0.85 + along, out * 1.45, out * 0.85 - along], BEHIND, deep)


static func _face(m: Models.Mesher, animal: String, face: String, color: Color) -> void:
	var eye := Vector2(0.52, 0.92) if animal == "frog" else EYE
	var front := 0.34 if animal == "frog" else 0.0
	for side: float in [-1.0, 1.0]:
		_eye(m, Vector2(side * eye.x, eye.y), face, side, front)
		if face != "cool":
			_disc(m, _on(side * 0.66, -0.2), Vector2(0.15, 0.1), SpeedCars.CHEEK, 4)
	if face == "cool":
		var bridge := front + 0.05 if front > 0.0 else _on(0.0, eye.y).z
		_stroke(m, Vector3(-eye.x, eye.y + 0.05, bridge), Vector2(eye.x, eye.y + 0.05), 0.07, Kit.INK)
	_mouth(m, face, color)


static func _eye(m: Models.Mesher, at: Vector2, face: String, side: float, front: float) -> void:
	var spot := _on(at.x, at.y) if front == 0.0 else Vector3(at.x, at.y, front)
	var ahead := Vector3(0, 0, 0.02)
	# A frog's eyes are white balls of their own: without the white they sink into its color.
	if front > 0.0 and not face in ["cool", "googly"]:
		_disc(m, spot - ahead * 0.5, Vector2.ONE * 0.27, Kit.WHITE, 8)
	match face:
		"cool":
			var z := spot.z + 0.04
			m.quad([Vector3(at.x - 0.27, at.y + 0.17, z), Vector3(at.x + 0.27, at.y + 0.17, z),
				Vector3(at.x + 0.2, at.y - 0.17, z), Vector3(at.x - 0.2, at.y - 0.17, z)], Kit.INK, Vector3.BACK)
		"star":
			for i in 10:
				var a := Vector2.from_angle(PI / 2.0 + TAU * i / 10.0) * (0.3 if i % 2 == 0 else 0.13)
				var b := Vector2.from_angle(PI / 2.0 + TAU * (i + 1) / 10.0) * (0.13 if i % 2 == 0 else 0.3)
				m.flat(spot + ahead, spot + ahead + Vector3(a.x, a.y, 0), spot + ahead + Vector3(b.x, b.y, 0),
					Angel.GOLD, Vector3.BACK)
		"googly":
			_disc(m, spot, Vector2.ONE * 0.25, Kit.WHITE, 8)
			_disc(m, spot + Vector3(side * 0.07, -0.07 * side, 0.03), Vector2.ONE * 0.12, Kit.INK, 6)
		"wink" when side > 0.0:
			_stroke(m, Vector3(at.x - 0.16, at.y, spot.z), at + Vector2(0.16, 0.03), 0.09, Kit.INK)
		_:
			_disc(m, spot, Vector2(0.14, 0.18), Kit.INK, 6)
			m.flat(spot + Vector3(-0.07, 0.07, 0.02), spot + Vector3(0.05, 0.1, 0.02), spot + Vector3(0, -0.02, 0.02),
				Kit.WHITE, Vector3.BACK)


static func _mouth(m: Models.Mesher, face: String, color: Color) -> void:
	# Under the elephant's trunk and the snouts alike, and before them.
	var z := 1.17
	if face == "teeth":
		m.quad([Vector3(-0.3, -0.42, z), Vector3(0.3, -0.42, z), Vector3(0.2, -0.72, z), Vector3(-0.2, -0.72, z)],
			Kit.INK, Vector3.BACK)
		m.quad([Vector3(-0.2, -0.43, z + 0.01), Vector3(0.2, -0.43, z + 0.01), Vector3(0.18, -0.55, z + 0.01),
			Vector3(-0.18, -0.55, z + 0.01)], Kit.WHITE, Vector3.BACK)
		return
	var smile: Array[Vector2] = [Vector2(-0.27, -0.47), Vector2(-0.1, -0.58), Vector2(0.1, -0.58),
		Vector2(0.27, -0.47)]
	for i in smile.size() - 1:
		_stroke(m, Vector3(smile[i].x, smile[i].y, z), smile[i + 1], 0.09, Kit.INK)
	if face == "tongue":
		_disc(m, Vector3(0.06, -0.72, z + 0.02), Vector2(0.16, 0.2), color.lerp(HeadMesh.PINK, 0.85), 6)


# A pale muzzle with an ink nose.
static func _snout(m: Models.Mesher, pale: Color) -> void:
	_disc(m, Vector3(0, -0.38, 1.1), Vector2(0.46, 0.32), pale, 8)
	_disc(m, Vector3(0, -0.2, 1.14), Vector2(0.15, 0.1), Kit.INK, 6)


static func _nose(m: Models.Mesher, color: Color) -> void:
	_shape(m, [Vector2(-0.13, -0.22), Vector2(0.13, -0.22), Vector2(0, -0.37)], 1.08, color)


static func _hat(m: Models.Mesher, deep: Color, hat: String, bow_front: float) -> void:
	var top := Vector3(0, 0.95, 0)
	match hat:
		"antenna":
			m.cylinder(top + Vector3(0, 0.28, 0), Vector3(0.1, 0.1, 0.6), Kit.INK, 4)
			m.ball(top + Vector3(0, 0.7, 0), Vector3.ONE * 0.26, Kit.WHITE, Vector2i(5, 3))
		"bow":
			for x: float in [-1.0, 1.0]:
				_shape(m, [Vector2(0, 1.08), Vector2(x * 0.6, 1.42), Vector2(x * 0.6, 0.76)], bow_front, Kit.WHITE)
			_disc(m, Vector3(0, 1.08, bow_front + 0.03), Vector2.ONE * 0.17, deep, 6)
		"cap":
			m.ball(Vector3(0, 0.62, 0), Vector3(1.02, 0.62, 1.0), deep, Vector2i(8, 3), PI / 2.0)
			m.box(Vector3(1.04, 0.68, 0.2), Vector3(0.66, 0.13, 0.8), deep)
		"tuft":
			for i in 3:
				var out := Vector2.UP.rotated((i - 1) * 0.6) * Vector2(1, -1)
				var along := out.orthogonal() * 0.2
				_shape(m, [out * 0.9 + along, out * 1.55, out * 0.9 - along], 0.3, Kit.WOOD)
		"party":
			m.cylinder(top + Vector3(0, 0.1, 0), Vector3(0.62, 0.34, 0.5), deep, 6)
			m.cylinder(top + Vector3(0, 0.6, 0), Vector3(0.34, 0.06, 0.5), Kit.WHITE, 6)
			m.ball(top + Vector3(0, 0.9, 0), Vector3.ONE * 0.22, Kit.WHITE, Vector2i(5, 3))


# A gold band over the head, higher over long ears or a tall hat, and a small white wing at each side.
static func _angel(m: Models.Mesher, tall: bool) -> void:
	var high := 2.15 if tall else 1.55
	for i in 8:
		var a := Vector2.from_angle(TAU * i / 8.0) * 0.6
		var b := Vector2.from_angle(TAU * (i + 1) / 8.0) * 0.6
		var out := Vector3(a.x + b.x, 0, a.y + b.y)
		m.quad([Vector3(a.x, high, a.y), Vector3(b.x, high, b.y), Vector3(b.x, high + 0.16, b.y),
			Vector3(a.x, high + 0.16, a.y)], Angel.GOLD, out)
	for side: float in [-1.0, 1.0]:
		_shape(m, [Vector2(side * 0.75, -0.75), Vector2(side * 1.55, -0.35), Vector2(side * 1.62, -0.72),
			Vector2(side * 1.4, -0.9), Vector2(side * 1.42, -1.12), Vector2(side * 0.8, -1.05)], BEHIND, Kit.WHITE)


# The place on the front of the skull, a little over it.
static func _on(x: float, y: float) -> Vector3:
	var skull := SpeedCars.SKULL
	var deep := sqrt(maxf(0.0, 1.0 - pow(x / skull.x, 2.0) - pow(y / skull.y, 2.0)))
	return Vector3(x, y, skull.z * deep + OVER_SKIN)


# A flat shape facing front: a fan from its first corner.
static func _shape(m: Models.Mesher, corners: Array[Vector2], z: float, color: Color) -> void:
	for i in range(1, corners.size() - 1):
		m.flat(Vector3(corners[0].x, corners[0].y, z), Vector3(corners[i].x, corners[i].y, z),
			Vector3(corners[i + 1].x, corners[i + 1].y, z), color, Vector3.BACK)


static func _disc(m: Models.Mesher, at: Vector3, size: Vector2, color: Color, sides: int) -> void:
	var corners: Array[Vector2] = []
	for i in sides:
		corners.append(Vector2(at.x, at.y) + Vector2.from_angle(TAU * i / sides) * size)
	_shape(m, corners, at.z, color)


# A flat line from one place to another, as far forward as `from` is.
static func _stroke(m: Models.Mesher, from: Vector3, to: Vector2, wide: float, color: Color) -> void:
	var start := Vector2(from.x, from.y)
	var half := (to - start).orthogonal().normalized() * wide * 0.5
	var corners: Array[Vector2] = [start + half, to + half, to - half, start - half]
	_shape(m, corners, from.z, color)
