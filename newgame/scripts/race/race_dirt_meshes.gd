## The shapes of the dirt: a chunky brown clod, a soft brown puff of dust and a flat piece of wheel mark. All unlit and
## brown, so that none reads as the white puffs of a knock in either renderer.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const Flat := preload("res://scripts/race/race_flat.gd")

const CLOD_DARK := Color("#6b4526")
const CLOD_LIGHT := Color("#94663a")
## Darker than the worn earth, or a puff over it is not seen.
const DUST := Color("#9a6c3c")
const MARK := Color("#6e4a28")


## The three, made once and kept (race_kept_meshes.gd).
static func kept_clod() -> ArrayMesh:
	return Kept.mesh(&"clod", clod)


static func kept_dust() -> ArrayMesh:
	return Kept.mesh(&"dust", dust)


static func kept_mark() -> ArrayMesh:
	return Kept.mesh(&"mark", Flat.mark.bind(MARK))


## About 1 in radius, of two lumps in two browns.
static func clod() -> ArrayMesh:
	var m := Models.Mesher.new()
	m.ball(Vector3.ZERO, Vector3(1.0, 0.8, 0.9), CLOD_DARK, Vector2i(5, 3))
	m.ball(Vector3(0.3, 0.45, 0.2), Vector3.ONE * 0.6, CLOD_LIGHT, Vector2i(5, 3))
	return m.mesh(Flat.paint())


static func dust() -> ArrayMesh:
	var m := Models.Mesher.new()
	m.ball(Vector3.ZERO, Vector3(1.0, 0.8, 1.0), DUST, Vector2i(8, 5))
	return m.mesh(Flat.paint(true))
