## How far a finished model reaches on the stage while the reveal turns it and its own parts spin, at size 1 and around
## the point where the stand holds it. The tiny size has the same outline as the big one with a tenth of its corners.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Plain := preload("res://scripts/shape/shape_reveal_plain.gd")

## The turn is looked at in this many steps, from its start to its end.
const TURNS := 5
## A spinning part (a mill's sails, the sun's rays) is looked at in this many steps of its circle.
const SPINS := 16
## For what the tiny size leaves out.
const SPARE := 1.0


static func of(data: ModelData) -> Rect2:
	var arrays := data.arrays if data.tiny_arrays.is_empty() else data.tiny_arrays
	var corners := _with_spins(data, arrays)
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


## All corners, those of the spinning parts at every step of their circle.
static func _with_spins(data: ModelData, arrays: Array) -> PackedVector3Array:
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if data.spin_parts == 0:
		return corners
	var parts: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var spinning := PackedVector3Array()
	for i in corners.size():
		if (data.spin_parts >> int(parts[i].x + 0.5)) & 1 == 1:
			spinning.append(corners[i] - data.hub)
	var out := corners.duplicate()
	for step in range(1, SPINS):
		out.append_array(Transform3D(Basis(data.axle.normalized(), TAU * step / SPINS), data.hub) * spinning)
	return out
