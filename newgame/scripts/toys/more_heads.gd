## The cat, bunny, dog, lion and dino, after the approved drawing (its points, see head_rims.gd), and the pale snout
## that the bear shares with two of them.
extends RefCounted

const Head := preload("res://scripts/toys/head.gd")
const Part := preload("res://scripts/toys/head_part.gd")
const Rims := preload("res://scripts/toys/head_rims.gd")
const Shapes := preload("res://scripts/toys/head_shapes.gd")


## A flat part with these corners, `thick` from its middle to each face, its middle `front` forward.
static func _flat(rim: PackedVector2Array, front: float, thick: float, paint: Part.Paint) -> Part:
	var middle := Vector2.ZERO
	for p in rim:
		middle += p / rim.size()
	var out := Part.new(Vector3(middle.x, middle.y, front), Vector3(0, 0, thick), paint)
	out.rim = rim
	return out


## A pale snout with an ink nose, the mouth lying on it.
static func snout(out: Head) -> void:
	_muzzle(out, Vector3(0.46, 0.34, 0.2))
	out.details.append(Part.new(Vector3(0, -0.17, 0.96), Vector3(0.14, 0.1, 0.08), Part.Paint.INK, Vector2i(12, 4)))


static func _muzzle(out: Head, size: Vector3) -> void:
	out.muzzle = Part.new(Vector3(0, -0.37, 0.8), size, Part.Paint.PALE, Vector2i(20, 4))
	out.details.append(out.muzzle)


## Hats toward the forehead, in front of what stands on the head behind them; the cap smaller and higher.
static func _hats_forward(out: Head, more := 0.0) -> void:
	out.hat_moves = {"antenna": Transform3D(Basis.IDENTITY, Vector3(0, -0.02, 0.22 + more)),
		# The bow, on the forehead already, would float if it went further.
		"bow": Transform3D(Basis.IDENTITY, Vector3(0, -0.06, 0.4)),
		"cap": Transform3D(Basis.from_scale(Vector3.ONE * 0.72), Vector3(0, 0.36, 0.35 + more)),
		"tuft": Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.26 + more)),
		"party": Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0.3 + more))}


## The small face of the cat and the bunny: a pink nose, the mouth under it.
static func _pink_nosed(out: Head) -> void:
	var nose: PackedVector2Array = [Rims.at(57, 82), Rims.at(71, 82), Rims.at(64, 90)]
	out.details.append(_flat(Rims.soft(nose), 0.96, 0.04, Part.Paint.PINK))
	out.eye = Vector2(0.31, 0.13)
	out.mouth_high = -0.48
	out.mouth_size = 0.75
	out.cheek = Vector2(0.6, -0.16)


## A tongue about half as large again as the plain one, so that it is seen at a glance.
static func _big_tongue(out: Head) -> void:
	out.tongue_wide = 1.28
	out.tongue_long = 1.35


## Pointed ears, soft cones pink inside, and two whiskers a side.
static func cat() -> Head:
	var out := Head.new()
	out.animal = "cat"
	var ear: PackedVector2Array = [Vector2(21, 64), Vector2(59, 35), Vector2(25, 9)]
	var inner: PackedVector2Array = [Vector2(29, 50), Vector2(31, 23), Vector2(49, 37)]
	for side: float in [-1.0, 1.0]:
		var drawn := Rims.side_of(ear, side)
		out.parts.append(Shapes.ear(drawn[0], drawn[1], drawn[2], -0.31))
		out.details.append(_flat(Rims.soft(Rims.side_of(inner, side)), -0.21, 0.03, Part.Paint.PINK))
		for whisker: Vector2 in [Vector2(90, 87), Vector2(95, 98)]:
			var line := Rims.line(Vector2(side * 24, 76 - whisker.x) * Rims.POINT,
				Vector2(side * 43, 76 - whisker.y) * Rims.POINT, 0.04)
			var on_skin := _flat(line, 0.25, 0.01, Part.Paint.INK)
			on_skin.drape = true
			out.details.append(on_skin)
	_pink_nosed(out)
	_big_tongue(out)
	_hats_forward(out, 0.12)
	out.halo_high = 1.6
	return out


## Two long upright ears, pink inside.
static func bunny() -> Head:
	var out := Head.new()
	out.animal = "bunny"
	for side: float in [-1.0, 1.0]:
		out.parts.append(Part.new(Vector3(side * 0.43, 1.3, -0.33), Vector3(0.26, 0.65, 0.14), Part.Paint.DEEP,
			Vector2i(20, 4)))
		out.details.append(Part.new(Vector3(side * 0.43, 1.27, -0.2), Vector3(0.12, 0.46, 0.04), Part.Paint.PINK,
			Vector2i(16, 2)))
	_pink_nosed(out)
	_big_tongue(out)
	_hats_forward(out, 0.1)
	# The tuft's side locks would reach into the ears.
	out.hat_moves["tuft"] = Transform3D(Basis.from_scale(Vector3.ONE * 0.82), Vector3(0, 0.17, 0.45))
	out.halo_high = 2.3
	return out


## Long ears hanging at the sides, over the head, their tops leaning in.
static func dog() -> Head:
	var out := Head.new()
	out.animal = "dog"
	for side: float in [-1.0, 1.0]:
		out.parts.append(Shapes.hanging(Vector2(side * 0.93, 0.08), Vector3(0.31, 0.68, 0.2), side * deg_to_rad(20.0)))
	snout(out)
	_big_tongue(out)
	out.eye = Vector2(0.33, 0.13)
	out.mouth_high = -0.45
	out.mouth_size = 0.75
	out.cheek = Vector2(0.55, -0.17)
	out.hat_moves = {"cap": Transform3D(Basis.from_scale(Vector3.ONE * 0.6), Vector3(0, 0.55, 0.3))}
	out.halo_high = 1.45
	return out


## A mane of fourteen round tufts all round the head and over its back. The wings sit behind it.
static func lion() -> Head:
	var out := Head.new()
	out.animal = "lion"
	out.parts.append(Shapes.mane())
	out.details.append_array(Shapes.back_tufts())
	out.wings_back = 0.9
	out.wings_drop = 2.2
	out.wings_back_driving = 3.1
	snout(out)
	_big_tongue(out)
	out.eye = Vector2(0.33, 0.15)
	out.mouth_high = -0.45
	out.mouth_size = 0.75
	out.cheek = Vector2(0.66, -0.17)
	_hats_forward(out, 0.12)
	out.halo_high = 1.55
	return out


## A crest of five round spikes, three more down the back of the head, a pale snout with two nostrils.
static func dino() -> Head:
	var out := Head.new()
	out.animal = "dino"
	# Each spike: its foot in the drawing's points, its lean and its size.
	var crest: Array[Vector4] = [Vector4(64, 30, 0, 1.25), Vector4(38, 37, -0.5, 1.05), Vector4(90, 37, 0.5, 1.05),
		Vector4(19, 58, -1.05, 0.95), Vector4(109, 58, 1.05, 0.95)]
	for spike in crest:
		out.parts.append(Shapes.spike(Vector2(spike.x, spike.y), spike.z, spike.w, -0.45))
	# Down the back: how far round from the top, and the size.
	for behind: Vector2 in [Vector2(48, 1.4), Vector2(84, 1.25), Vector2(118, 1.05)]:
		out.parts.append(Shapes.back_spike(deg_to_rad(behind.x), behind.y))
	_muzzle(out, Vector3(0.52, 0.37, 0.2))
	_big_tongue(out)
	for side: float in [-1.0, 1.0]:
		out.details.append(Part.new(Vector3(side * 0.2, -0.22, 0.96), Vector3(0.06, 0.08, 0.05), Part.Paint.INK,
			Vector2i(10, 3)))
	out.eye = Vector2(0.32, 0.18)
	out.mouth_high = -0.53
	out.mouth_size = 0.72
	out.cheek = Vector2(0.68, -0.15)
	_hats_forward(out, 0.12)
	# The tuft's back lock would reach into the crest.
	out.hat_moves["tuft"] = Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.48))
	out.halo_high = 1.75
	return out
