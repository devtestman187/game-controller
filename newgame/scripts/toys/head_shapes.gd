## The rounded parts of the heads, each as the rings of its surface: soft cones (the cat's ears, the dino's spikes),
## the dog's hanging ears, which lie on the skull, and the lion's mane. Seen from the front they are the outlines of
## the approved drawing (its points, see head_rims.gd). Sizes are in units of a head of radius 1.
extends RefCounted

const Part := preload("res://scripts/toys/head_part.gd")
const Rims := preload("res://scripts/toys/head_rims.gd")
const Loft := preload("res://scripts/loft.gd")

## A cat's ear: corners round it, its depth before and behind its middle, and its rings from foot to tip: how far
## along, and how wide against the foot.
const EAR_SIDES := 10
const EAR_FRONT := 0.09
const EAR_BACK := 0.34
const EAR_RINGS: Array[Vector2] = [Vector2(0, 1), Vector2(0.4, 0.6), Vector2(0.68, 0.32), Vector2(0.84, 0.15),
	Vector2(0.9, 0)]
## A spike's rings, in the drawing's points from its foot's middle: how high, and half as wide.
const SPIKE_RINGS: Array[Vector2] = [Vector2(9, 13), Vector2(-5, 9.5), Vector2(-12.5, 5), Vector2(-16.5, 0)]
## A spike's half depth against its half width.
const SPIKE_DEEP := 0.75
## The dog's ears: corners round and rings from top to bottom, how far their middles stay over the skull, and the
## depth their middles never go behind.
const DOG_SIDES := 12
const DOG_RINGS := 9
const DOG_LIFT := 0.045
const DOG_BEHIND := 0.36
## The mane: its tufts, their reach from the head's middle and their own radius; corners a tuft, and the reach and
## depths of its inner front edge, its widest, its back and the middle of the back.
const TUFTS := 14
const TUFT_AT := 1.0
const TUFT := 0.3
const TUFT_CORNERS := 3
const MANE_INNER := 0.84
const MANE_FRONT := -0.2
const MANE_WIDE := -0.48
const MANE_BACK := -0.86
const MANE_MIDDLE := -1.1
## How far in the back of a notch and of a tuft are, against the rim in front of them.
const BACK_IN := Vector2(0.68, 0.84)
## The round tufts on the back of the head: how many in a ring, how far from the middle and how deep, their size, and
## the one in the middle.
const BACK_TUFTS := 8
const BACK_TUFT_AT := 0.76
const BACK_TUFT_DEPTH := -0.82
const BACK_TUFT := Vector3(0.34, 0.34, 0.34)
const CROWN_DEPTH := -1.02
const CROWN := Vector3(0.45, 0.45, 0.28)
const TUFT_DETAIL := Vector2i(8, 3)


## A part under these rings, its outline from the front the one given, or the hull round its corners.
static func part(surface: Array[PackedVector3Array], paint: Part.Paint, outline := PackedVector2Array()) -> Part:
	var flat := PackedVector2Array()
	var low := INF
	var high := -INF
	for ring in surface:
		for p in ring:
			flat.append(Vector2(p.x, p.y))
			low = minf(low, p.z)
			high = maxf(high, p.z)
	var shape := outline
	if shape.is_empty():
		shape = Geometry2D.convex_hull(flat)
		shape.resize(shape.size() - 1)
	var middle := Vector2.ZERO
	for p in shape:
		middle += p / shape.size()
	var out := Part.new(Vector3(middle.x, middle.y, (low + high) * 0.5), Vector3(0, 0, (high - low) * 0.5), paint)
	out.rim = shape
	out.rings = surface
	return out


## A soft ear: a cone on the line from `from` to `to`, up to `tip`, its middle `front` forward, its face in front
## nearly flat and its back round.
static func ear(from: Vector2, to: Vector2, tip: Vector2, front: float) -> Part:
	var foot := (from + to) * 0.5
	var half := (to - from) * 0.5
	var rings: Array[PackedVector3Array] = [_point(Vector3(foot.x, foot.y, front), EAR_SIDES)]
	for ring in EAR_RINGS:
		var at := foot.lerp(tip, ring.x)
		var across := Vector3(half.x, half.y, 0) * ring.y
		var deep := Vector3.BACK * minf(1.0, ring.y * 4.0)
		rings.append(Loft.oval(Vector3(at.x, at.y, front), across, deep * EAR_FRONT,
			-deep * EAR_BACK * pow(ring.y, 0.8), EAR_SIDES))
	return part(rings, Part.Paint.DEEP)


## A round spike: its foot's middle and lean as the drawing has them, `size` times as large, `front` forward.
static func spike(foot: Vector2, lean: float, size: float, front: float) -> Part:
	var up := Vector2(0, -1).rotated(lean)
	var along := Vector2(1, 0).rotated(lean)
	var rings: Array[PackedVector3Array] = []
	for ring in SPIKE_RINGS:
		var drawn := foot + up * (-ring.x * size)
		var side := drawn + along * ring.y * size
		var middle := Rims.at(drawn.x, drawn.y)
		var across := Rims.at(side.x, side.y) - middle
		var deep := Vector3.BACK * across.length() * SPIKE_DEEP
		rings.append(Loft.oval(Vector3(middle.x, middle.y, front), Vector3(across.x, across.y, 0), deep, -deep, 8))
	rings.push_front(_point(rings[0][0].lerp(rings[0][4], 0.5), 8))
	return part(rings, Part.Paint.DEEP)


## A round spike down the middle of the back of the head, `turn` radians back from the top, `size` times a crest's.
static func back_spike(turn: float, size: float) -> Part:
	var out := Vector3(0, cos(turn), -sin(turn))
	var along := Vector3(0, sin(turn), cos(turn))
	var rings: Array[PackedVector3Array] = []
	for ring in SPIKE_RINGS:
		var wide := ring.y * size * Rims.POINT
		var high := 1.0 + (9.0 - ring.x) * size * Rims.POINT * 0.9
		var middle := out * (high - 0.1) * Vector3(1.0, 0.95, 0.95)
		var deep := Vector3.RIGHT * wide * SPIKE_DEEP
		rings.append(Loft.oval(middle, along * wide, deep, -deep, 6))
	return part(rings, Part.Paint.DEEP)


## A long ear hanging at the side: an egg `size` large round `at`, turned by `turn`, bent over the skull so that all
## of its outline lies over the skin.
static func hanging(at: Vector2, size: Vector3, turn: float) -> Part:
	var rings: Array[PackedVector3Array] = []
	for i in DOG_RINGS:
		var down := PI * i / (DOG_RINGS - 1)
		var ring := PackedVector3Array()
		for j in DOG_SIDES:
			var round_a := TAU * j / DOG_SIDES
			var flat := at + Vector2(sin(down) * cos(round_a) * size.x, cos(down) * size.y).rotated(turn)
			var skin := 0.95 * sqrt(maxf(0.0, 1.0 - flat.x * flat.x - pow(flat.y / 0.95, 2.0)))
			var high := maxf(DOG_BEHIND, skin + DOG_LIFT)
			ring.append(Vector3(flat.x, flat.y, high + sin(down) * sin(round_a) * size.z))
		rings.append(ring)
	return part(rings, Part.Paint.DEEP)


## A thick wreath round the head with the drawing's tufts for its outline, closed behind.
static func mane() -> Part:
	var outline := Rims.scallops(TUFTS, TUFT_AT, TUFT, TUFT_CORNERS)
	var rings: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(),
		PackedVector3Array()]
	for i in outline.size():
		var rim := outline[i]
		# Whether this corner is on a tuft rather than in the notch between two.
		var on_tuft := i % TUFT_CORNERS > 0
		rings[0].append(_at(rim.normalized() * MANE_INNER, MANE_FRONT))
		rings[1].append(_at(rim, MANE_WIDE))
		rings[2].append(_at(rim * (BACK_IN.y if on_tuft else BACK_IN.x), MANE_BACK))
		rings[3].append(Vector3(0, 0, MANE_MIDDLE))
	return part(rings, Part.Paint.DEEP, outline)


## The round tufts over the mane's back, which make the back of the head a mane too. They lie on it and have no line.
static func back_tufts() -> Array[Part]:
	var out: Array[Part] = [Part.new(Vector3(0, 0, CROWN_DEPTH), CROWN, Part.Paint.DEEP, TUFT_DETAIL)]
	for i in BACK_TUFTS:
		var at := Vector2.from_angle(TAU * (i + 0.5) / BACK_TUFTS) * BACK_TUFT_AT
		out.append(Part.new(Vector3(at.x, at.y, BACK_TUFT_DEPTH), BACK_TUFT, Part.Paint.DEEP, TUFT_DETAIL))
	return out


static func _at(flat: Vector2, deep: float) -> Vector3:
	return Vector3(flat.x, flat.y, deep)


static func _point(at: Vector3, sides: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(sides)
	out.fill(at)
	return out
