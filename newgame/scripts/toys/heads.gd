## The animals' heads. Another animal is one more small function here with its own parts and places, and a line in
## _made(). Sizes are in units of a head of radius 1; they follow the approved picture (46 of its points are 1).
extends RefCounted

const Head := preload("res://scripts/toys/head.gd")
const Part := preload("res://scripts/toys/head_part.gd")
const MoreHeads := preload("res://scripts/toys/more_heads.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const NAMES := PlayerLook.ANIMALS

## Each animal's head, made at its first use.
static var _kept: Dictionary[String, Head] = {}


## The animal's name; the bear for one that is not known.
static func known(animal: String) -> String:
	return animal if NAMES.has(animal) else NAMES[0]


## The head of this animal; the bear for a name that is not known. All who ask share it: read it, never write into it.
static func of(animal: String) -> Head:
	var named := known(animal)
	if not _kept.has(named):
		var head := _made(named)
		for list: Array in [head.parts, head.details, head.trunk]:
			list.make_read_only()
		head.hat_moves.make_read_only()
		_kept[named] = head
	return _kept[named]


static func _made(animal: String) -> Head:
	match animal:
		"cat":
			return MoreHeads.cat()
		"bunny":
			return MoreHeads.bunny()
		"dog":
			return MoreHeads.dog()
		"lion":
			return MoreHeads.lion()
		"dino":
			return MoreHeads.dino()
		"elephant":
			return _elephant()
		"frog":
			return _frog()
		_:
			return _bear()


## Today's ears, set a little out and back so that the hats pass in front of them, pale inside; a pale snout with an
## ink nose.
static func _bear() -> Head:
	var out := Head.new()
	out.animal = "bear"
	for side: float in [-1.0, 1.0]:
		out.parts.append(Part.new(Vector3(side * 0.78, 0.76, -0.28), Vector3(0.34, 0.41, 0.18), Part.Paint.DEEP,
			Vector2i(20, 4)))
		out.details.append(Part.new(Vector3(side * 0.82, 0.8, -0.1), Vector3(0.19, 0.24, 0.05), Part.Paint.SKIN,
			Vector2i(16, 2)))
	MoreHeads.snout(out)
	out.eye = Vector2(0.36, 0.16)
	out.mouth_high = -0.45
	out.mouth_size = 0.75
	out.cheek = Vector2(0.66, -0.17)
	# The hats sit toward the forehead, in front of the ears; the cap is smaller and higher to pass between them.
	out.hat_moves = {"bow": Transform3D(Basis.IDENTITY, Vector3(0, -0.04, 0.38)),
		"cap": Transform3D(Basis.from_scale(Vector3.ONE * 0.72), Vector3(0, 0.36, 0.35)),
		"tuft": Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0.12)),
		"party": Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0.28))}
	out.halo_high = 1.45
	return out


## Wide flat ears behind the head, and a thick trunk from between the eyes with its round tip bent to one side; the
## mouth under it.
static func _elephant() -> Head:
	var out := Head.new()
	out.animal = "elephant"
	for side: float in [-1.0, 1.0]:
		out.parts.append(Part.new(Vector3(side * 0.98, 0.05, -0.15), Vector3(0.48, 0.62, 0.13), Part.Paint.DEEP,
			Vector2i(20, 4)))
		out.details.append(Part.new(Vector3(side * 1.04, 0.04, -0.02), Vector3(0.28, 0.42, 0.028), Part.Paint.SKIN,
			Vector2i(16, 2)))
	# The thin root dives into the face; from there the middle stays on or over the skin, so the ink stays thin.
	out.trunk = [Vector4(0, 0.28, 0.86, 0.09), Vector4(0, 0.16, 0.98, 0.2), Vector4(0, -0.01, 1.02, 0.245),
		Vector4(0, -0.19, 1.0, 0.22), Vector4(0.07, -0.31, 0.97, 0.19), Vector4(0.23, -0.36, 0.95, 0.165)]
	out.eye = Vector2(0.52, 0.37)
	out.mouth_high = -0.63
	out.mouth_size = 0.7
	# The mouth is small under the trunk, and the tongue would barely show.
	out.tongue_long = 1.65
	# A laugh reaches out on both sides of the trunk.
	out.laugh_wide = 1.55
	out.cheek = Vector2(0.67, -0.1)
	# The cap's peak would cut the right ear: a smaller cap, higher up.
	out.hat_moves = {"cap": Transform3D(Basis.from_scale(Vector3.ONE * 0.78), Vector3(0, 0.35, 0))}
	return out


## Two bumps on top with the eyes in white lenses, and a wide mouth. The hats keep their size and sit on the crown
## behind the bumps.
static func _frog() -> Head:
	var out := Head.new()
	out.animal = "frog"
	for side: float in [-1.0, 1.0]:
		out.parts.append(Part.new(Vector3(side * 0.58, 0.8, 0.4), Vector3.ONE * 0.34, Part.Paint.SKIN,
			Vector2i(20, 4)))
		# A thin ink ring round the white, which the pale bump alone would not set off.
		out.details.append(Part.new(Vector3(side * 0.58, 0.8, 0.61), Vector3(0.265, 0.265, 0.11), Part.Paint.INK,
			Vector2i(20, 2)))
		out.details.append(Part.new(Vector3(side * 0.58, 0.8, 0.63), Vector3(0.24, 0.24, 0.13), Part.Paint.WHITE,
			Vector2i(20, 4)))
	out.eye = Vector2(0.58, 0.8)
	out.eye_front = 0.77
	out.mouth_high = -0.34
	out.mouth_size = 1.15
	out.cheek = Vector2(0.62, -0.17)
	# A small crown between and behind the eyes, which a large one would hide.
	out.crown_place = Transform3D(Basis.from_scale(Vector3.ONE * 0.65), Vector3(0, 0.1, -0.2))
	# The bow rests on top of the two bumps, clear of the eyes.
	out.hat_moves = {"bow": Transform3D(Basis.IDENTITY, Vector3(0, 0.205, 0.4)),
		"cap": Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-26.0)), Vector3(0, 0.365, -0.16)),
		"tuft": Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0)),
		"party": Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12.0)), Vector3(0, 0.08, -0.24))}
	# High enough to clear the tipped-back cap.
	out.halo_high = 1.8
	return out
