## The animals' heads. Another animal is one more small function here with its own parts and places, and a line in
## of(). Sizes are in units of a head of radius 1; they follow the approved picture (46 of its points are 1).
extends RefCounted

const Head := preload("res://scripts/toys/head.gd")
const Part := preload("res://scripts/toys/head_part.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")


## The head of this animal; the bear for a name that is not known.
static func of(animal: String) -> Head:
	match animal:
		"elephant":
			return _elephant()
		"frog":
			return _frog()
		_:
			return _bear()


## Today's ears.
static func _bear() -> Head:
	var out := Head.new()
	out.animal = "bear"
	for side: float in [-1.0, 1.0]:
		out.parts.append(Part.new(Vector3(side * 0.65, 0.85, 0), Vector3(0.34, 0.45, 0.2), Part.Paint.DEEP,
			Vector2i(8, 5)))
	out.halo_high = 1.55
	return out


## Wide flat ears behind the head and a short trunk straight down the middle, the mouth under it.
static func _elephant() -> Head:
	var out := Head.new()
	out.animal = "elephant"
	for side: float in [-1.0, 1.0]:
		out.parts.append(Part.new(Vector3(side * 0.98, 0.05, -0.15), Vector3(0.48, 0.62, 0.13), Part.Paint.DEEP))
		out.details.append(Part.new(Vector3(side * 1.04, 0.04, -0.02), Vector3(0.28, 0.42, 0.028), Part.Paint.SKIN,
			Vector2i(10, 4)))
	out.trunk = [Vector4(0, 0.07, 0.82, 0.15), Vector4(0, -0.02, 1.04, 0.15), Vector4(0, -0.14, 1.15, 0.135),
		Vector4(0, -0.26, 1.2, 0.115)]
	out.eye = Vector2(0.45, 0.35)
	out.mouth_high = -0.6
	out.mouth_size = 0.8
	out.cheek = Vector2(0.66, -0.08)
	# The cap's peak would cut the right ear: a smaller cap, higher up.
	out.hat_moves = {"cap": Transform3D(Basis.from_scale(Vector3.ONE * 0.78), Vector3(0, 0.3, 0))}
	return out


## Two bumps on top with the eyes in white lenses, and a wide mouth.
static func _frog() -> Head:
	var out := Head.new()
	out.animal = "frog"
	for side: float in [-1.0, 1.0]:
		out.parts.append(Part.new(Vector3(side * 0.58, 0.8, 0.28), Vector3.ONE * 0.34, Part.Paint.OWN,
			Vector2i(10, 6)))
		out.details.append(Part.new(Vector3(side * 0.58, 0.8, 0.5), Vector3(0.265, 0.265, 0.14), Part.Paint.WHITE,
			Vector2i(12, 4)))
	out.eye = Vector2(0.58, 0.8)
	out.eye_front = 0.65
	out.mouth_high = -0.34
	out.mouth_size = 1.15
	out.cheek = Vector2(0.62, -0.17)
	# The bumps take the top of the head. The bow goes to one side, the other hats sit smaller or farther back.
	out.hat_swaps = {"bow": CarParts.BOW_SIDE}
	var tipped := Basis(Vector3.RIGHT, deg_to_rad(-30.0))
	out.hat_moves = {"bow": Transform3D(Basis.IDENTITY, Vector3(0, -0.16, 0)),
		"cap": Transform3D(tipped) * Transform3D(Basis.from_scale(Vector3.ONE * 0.5), Vector3(0, 0.575, 0)),
		"tuft": Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)),
		"party": Transform3D(Basis.from_scale(Vector3(0.55, 0.9, 0.55)), Vector3(0, 0.16, -0.3))}
	out.halo_high = 1.45
	return out
