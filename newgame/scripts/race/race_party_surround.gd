## Trees and bushes beyond the race's town, so that a wide screen's sides are a countryside and not bare green.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Town := preload("res://scripts/speed_town.gd")

## Grid of places on each side, in units from the board's middle; the town ends at 30.
const FROM_X := 33.0
const TO_X := 63.0
const HALF_Z := 33.0
const LOT := 6.0
const JITTER := 1.8
## The same countryside every race.
const SEED := 22


static func build(kit: Kit, parent: Node) -> void:
	var trees: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for column in int((TO_X - FROM_X) / LOT) + 1:
		for row in int(HALF_Z * 2.0 / LOT) + 1:
			for side: float in [-1.0, 1.0]:
				var at := Vector3(side * (FROM_X + column * LOT + rng.randf_range(-JITTER, JITTER)), 0.0,
					row * LOT - HALF_Z + rng.randf_range(-JITTER, JITTER))
				var spot := Transform3D(Basis.IDENTITY, at)
				if rng.randf() < 0.6:
					trees.append(spot)
				else:
					bushes.append(spot)
	kit.multi(Town.tree_mesh(kit), "FarTrees", trees, false, parent)
	kit.multi(Town.bush_mesh(kit), "FarBushes", bushes, false, parent)
