## What stands out of the dragon's skin (dragon.gd): horns and ears, wings, spikes, scarf and claws.
extends RefCounted

const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Carved := preload("res://tools/models/kit/carved_skin.gd")
const Bits := preload("res://tools/models/kit/carved_bits.gd")

const YELLOW := Color("#F7C21E")
const ORANGE := Color("#F08A3C")
const PURPLE := Color("#A66CFF")
const CREAM := Color("#FFF6E3")
const RED := Color("#D8432F")

## A leaf's corners, for the ears and the tail's tip.
const LEAF: Array[Vector2] = [Vector2(-0.6, -1.0), Vector2(0.6, -1.0), Vector2(1.0, -0.1), Vector2(0.45, 0.75),
	Vector2(-0.1, 1.0), Vector2(-0.8, 0.4), Vector2(-1.0, -0.3)]
## Where each wing grows out of the back, and a wing's wrist and finger tips from there, for the left one.
const WING_ROOT := Vector3(4.0, 29.0, -6.0)
const WRIST := Vector2(-13.0, 24.0)
const TIPS: Array[Vector2] = [Vector2(-26.5, 35.0), Vector2(-27.0, 20.0), Vector2(-21.0, 7.0)]


## Two golden horns with a ring at the foot, and two purple ears.
static func horns_and_ears(m: Mesher, head: Transform3D) -> void:
	for side: float in [1.0, -1.0]:
		var foot := head * Vector3(5.4 * side, 8.6, -0.5)
		var way := head.basis * Vector3(2.4 * side, 8.6, 0.0)
		Bits.horn(m, foot, way, 3.0, YELLOW)
		Bits.horn(m, foot + way * 0.12, way * 0.22, 3.2, YELLOW.darkened(0.16))
		var ear := head * Transform3D(Basis(Vector3.BACK, -0.9 * side), Vector3(11.4 * side, 3.0, -1.5))
		Bits.leaf(m, ear, Vector3(3.0 * side, 4.8, 1.2), LEAF, PURPLE)


## A wing spread out and up from the back: thick flat cloth between an arm and three fingers of square wood.
static func wing(m: Mesher, side: float) -> void:
	var mirror := Vector2(-side, 1.0)
	m.place = Transform3D(Basis(Vector3.UP, -0.16 * side), Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z))
	var wrist := WRIST * mirror
	var line := PackedVector2Array([Vector2.ZERO, wrist, TIPS[0] * mirror])
	for i in 3:
		var next := TIPS[i + 1] * mirror if i < 2 else Vector2(0, -4.0)
		line.append(((TIPS[i] * mirror + next) * 0.5).lerp(wrist, 0.24))
		line.append(next)
	m.prism(line, Vector3(-0.6, 0.6, 0.4), PURPLE.lightened(0.28), true)
	m.accent = 1.0
	_bone(m, Vector2(0, -2.0), wrist, 3.4)
	for tip in TIPS:
		_bone(m, wrist, tip * mirror, 2.4)
	Bits.stone(m, Transform3D(Basis.IDENTITY, Vector3(wrist.x, wrist.y, 0)), Vector3(2.1, 2.1, 1.9), PURPLE, 6)
	m.accent = 0.0
	Bits.horn(m, Vector3(wrist.x, wrist.y + 1.2, 0), Vector3(side * 1.0, 3.6, 0), 1.1, CREAM)
	m.place = Transform3D.IDENTITY


static func _bone(m: Mesher, a: Vector2, b: Vector2, wide: float) -> void:
	var across := (b - a).normalized().orthogonal() * wide * 0.5
	m.prism([a + across, b + across * 0.55, b - across * 0.55, a - across], Vector3(-1.3, 1.3, 0.5), PURPLE, true)


## Orange spikes down the back of the head, the neck and the back, and the leaf at the tail's end.
static func spikes(m: Mesher, skin: Carved) -> void:
	# Each is (from x, from y, way's lean to the left in radians, size), looking from outside toward that point.
	for spike: Vector4 in [Vector4(9, 47, 1.0, 2.5), Vector4(8, 37, 1.1, 2.5), Vector4(1, 28, 0.95, 2.7),
			Vector4(-6, 17, 0.85, 2.6), Vector4(-10, 12, 1.0, 2.2)]:
		var way := Vector3(-sin(spike.z), cos(spike.z), 0)
		var at := skin.touch(Vector3(spike.x, spike.y, -1.0) + way * 30.0, -way)
		Bits.horn(m, at.origin, way * spike.w * 1.9, spike.w, ORANGE)
	Bits.leaf(m, Transform3D(Basis(Vector3.BACK, -1.4), Vector3(-4.6, 2.9, 17.6)), Vector3(2.5, 3.4, 1.4), LEAF,
		ORANGE)


## The scarf around the neck, low enough for air under the chin, its knot and two hanging ends, in the winner's color.
static func scarf(m: Mesher) -> void:
	m.accent = 1.0
	Bits.collar(m, Transform3D(Basis(Vector3.BACK, -0.6), Vector3(8.4, 33.3, 4.7)), 7.9, 2.8, RED)
	Bits.stone(m, Transform3D(Basis.IDENTITY, Vector3(7.0, 30.5, 11.0)), Vector3(2.7, 2.5, 2.2), RED, 6)
	for end: Vector2 in [Vector2(0.2, 9.4), Vector2(-0.55, 11.8)]:
		m.place = Transform3D(Basis(Vector3.BACK, end.x), Vector3(7.0, 30.1, 13.0 + end.x))
		m.prism([Vector2(-1.4, 0), Vector2(1.4, 0), Vector2(2.4, -end.y), Vector2(-2.0, 0.6 - end.y)],
			Vector3(-0.8, 0.9, 0.5), RED, true)
	m.place = Transform3D.IDENTITY
	m.accent = 0.0


## Three cream claws on each foot and on each lifted paw.
static func claws(m: Mesher) -> void:
	for foot: Vector3 in [Vector3(2.4, 1.9, 11.0), Vector3(-9.6, 1.9, -4.2)]:
		Bits.claws(m, foot, Vector2(0.75, 0.66), 1.3, CREAM)
	for side: float in [1.0, -1.0]:
		Bits.claws(m, Vector3(3.0 + 11.5 * side, 21.4, 15.3), Vector2(0.2 * side, 1.0), 1.1, CREAM)
