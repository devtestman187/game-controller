## How far a finished model reaches on the stage while the reveal turns it, at size 1 and around the point where the
## stand holds it. The tiny size has the same outline as the big one with a tenth of its corners.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Plain := preload("res://scripts/shape/shape_reveal_plain.gd")

## The turn is looked at in this many steps, from its start to its end.
const TURNS := 5
## For what the tiny size leaves out.
const SPARE := 1.0


static func of(data: ModelData) -> Rect2:
	var arrays := data.arrays if data.tiny_arrays.is_empty() else data.tiny_arrays
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var least := Vector2(INF, INF)
	var most := -least
	for i in TURNS + 1:
		var turned := Plain.TURN_BACK_DEG + Plain.TURN_ON_DEG * i / TURNS
		var pose := Basis(Vector3.RIGHT, deg_to_rad(Plain.LEAN_DEG)) * Basis(Vector3.UP, deg_to_rad(turned))
		for corner in Transform3D(pose, pose * Vector3(0, data.ground, 0)) * corners:
			var at := Vector2(corner.x, corner.y)
			least = least.min(at)
			most = most.max(at)
	return Rect2(least, most - least).grow(SPARE)
