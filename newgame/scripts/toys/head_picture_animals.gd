## The eight animals: what sits behind the round head, the head, and what lies on its face.
extends RefCounted

const Pen := preload("res://scripts/toys/head_picture_pen.gd")

const MIDDLE := Vector2(64, 76)
const RADIUS := Vector2(46, 46)
## Inside the ring of the player's color.
const SKIN := Vector2(36, 36)
const PINK := Color("#f3a9b6")
const NOSE_PINK := Color("#ee6f85")
const SHINE := Color(1, 1, 1, 0.4)


static func head(pen: Pen, animal: String) -> void:
	_behind(pen, animal)
	pen.ringed(MIDDLE, RADIUS, pen.color)
	pen.tag = &"skin"
	pen.oval(MIDDLE, SKIN, pen.skin)
	pen.tag = &""
	pen.line(Pen.arc(MIDDLE, Vector2(41, 41), 205, 248), SHINE, 4.5)
	_on_face(pen, animal)


static func _behind(pen: Pen, animal: String) -> void:
	match animal:
		"bear":
			for x: float in [30.0, 98.0]:
				pen.ringed(Vector2(x, 39), Vector2(17, 17), pen.deep)
				pen.oval(Vector2(x, 40), Vector2(9, 9), pen.skin)
		"cat":
			var ear := PackedVector2Array([Vector2(22, 62), Vector2(26, 16), Vector2(58, 37)])
			var inner := PackedVector2Array([Vector2(29, 46), Vector2(31, 28), Vector2(46, 37)])
			for flip: bool in [false, true]:
				pen.outlined(Pen.mirrored(ear) if flip else ear, pen.deep)
				pen.outlined(Pen.mirrored(inner) if flip else inner, PINK, 0.8)
		"bunny":
			for side: float in [-1.0, 1.0]:
				var at := Vector2(64 + side * 20, 23)
				pen.outlined(Pen.tilted(at, Vector2(12, 29), side * 0.1), pen.deep)
				pen.polygon(Pen.tilted(at + Vector2(0, 1), Vector2(5.5, 21), side * 0.1), PINK)
		"elephant":
			for side: float in [-1.0, 1.0]:
				pen.ringed(Vector2(64 + side * 44, 71), Vector2(22, 29), pen.deep)
				pen.oval(Vector2(64 + side * 47, 72), Vector2(13, 19), pen.skin)
		"lion":
			_mane(pen)
		"dino":
			_spikes(pen)


# All the ink first and then all the hair, so that the mane has one scalloped edge and no lines inside.
static func _mane(pen: Pen) -> void:
	for ink: bool in [true, false]:
		for i in 14:
			var at := MIDDLE + Vector2.from_angle(TAU * i / 14.0) * 41.0
			pen.oval(at, Vector2.ONE * (13.0 + (Pen.LINE if ink else 0.0)), Pen.INK if ink else pen.deep)


static func _spikes(pen: Pen) -> void:
	var spike := PackedVector2Array([Vector2(-13, 9), Vector2(-9, -6), Vector2(0, -17), Vector2(9, -6), Vector2(13, 9)])
	# Each as its place, its lean and its size.
	for each: Vector4 in [Vector4(38, 37, -0.5, 1.05), Vector4(90, 37, 0.5, 1.05), Vector4(19, 58, -1.05, 0.85),
			Vector4(109, 58, 1.05, 0.85), Vector4(64, 30, 0.0, 1.25)]:
		var place := Transform2D(each.z, Vector2.ONE * each.w, 0.0, Vector2(each.x, each.y))
		pen.outlined(place * spike, pen.deep)


static func _on_face(pen: Pen, animal: String) -> void:
	match animal:
		"dog":
			_dog_ears(pen)
			_muzzle(pen)
		"bear", "lion":
			_muzzle(pen)
		"cat":
			_whiskers(pen)
			_small_nose(pen)
		"bunny":
			_small_nose(pen)
		"elephant":
			_trunk(pen)
		"dino":
			pen.oval(Vector2(64, 93), Vector2(24, 17), pen.pale)
			pen.tag = &"nose"
			for x: float in [55.0, 73.0]:
				pen.oval(Vector2(x, 85), Vector2(2.8, 3.8), Pen.INK)
			pen.tag = &""


static func _dog_ears(pen: Pen) -> void:
	var ear := Pen.tilted(Vector2(20, 66), Vector2(13, 30), 0.36)
	pen.outlined(ear, pen.deep)
	pen.outlined(Pen.mirrored(ear), pen.deep)


static func _muzzle(pen: Pen) -> void:
	pen.oval(Vector2(64, 93), Vector2(21, 15), pen.pale)
	pen.tag = &"nose"
	pen.oval(Vector2(64, 83.5), Vector2(8.5, 6.5), Pen.INK)
	pen.oval(Vector2(61, 81.5), Vector2(2.6, 1.8), Pen.WHITE)
	pen.tag = &""


static func _small_nose(pen: Pen) -> void:
	pen.tag = &"nose"
	pen.outlined(PackedVector2Array([Vector2(58, 82), Vector2(70, 82), Vector2(64, 88)]), NOSE_PINK, 2.2)
	pen.tag = &""


static func _whiskers(pen: Pen) -> void:
	for side: float in [-1.0, 1.0]:
		for q: float in [0.0, 6.0]:
			pen.line(PackedVector2Array([Vector2(64 + side * 24, 89 + q), Vector2(64 + side * 43, 85 + q * 2.0)]),
				Pen.INK, 2.6)


# Straight down the middle, so that the mouth under it sits in the middle too.
static func _trunk(pen: Pen) -> void:
	var trunk := PackedVector2Array([Vector2(64, 68), Vector2(64, 87)])
	pen.tag = &"nose"
	pen.line(trunk, Pen.INK, 22.0)
	# A shade between the face and the player's color, so that the trunk reads as its own part.
	var hide := pen.skin.lerp(pen.color, 0.45)
	pen.line(trunk, hide, 15.0)
	pen.tag = &""
	# Takes away the line's round top, so that the trunk grows out of the face.
	pen.oval(Vector2(64, 63), Vector2(11.5, 10), pen.skin)
	for y: float in [76.0, 83.0]:
		pen.line(PackedVector2Array([Vector2(59.5, y), Vector2(64, y + 1.8), Vector2(68.5, y)]), pen.deep, 2.4)
