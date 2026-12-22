## How the rules' board becomes the 3D world: x to the right, tile y to +z, the board's middle at the origin.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Data := preload("res://scripts/rally/rally_track_data.gd")

## Gives the 2-tile road the width of the speed scene's road, which the car models were drawn for.
const UNITS_PER_TILE := 3.2


static func to_world(tile_x: float, tile_y: float, height := 0.0) -> Vector3:
	var middle := Data.BOARD_TILES * 0.5
	return Vector3((tile_x - middle) * UNITS_PER_TILE, height, (tile_y - middle) * UNITS_PER_TILE)


## The world point of a place on the road: progress along the loop and tiles to the right of the middle.
static func on_road(track: RallyTrack, progress: float, lateral: float, height: float) -> Vector3:
	var p: RallyVec = track.point_beside(progress, lateral)
	return to_world(p.x, p.y, height)


## The world direction of a heading in the rules' angle (0 to the right, growing toward +y).
static func heading(angle: float) -> Vector3:
	return Vector3(cos(angle), 0, sin(angle))


## A flat piece of road between two progresses. across is (left lateral, right lateral, height in units). from and to
## stay full floats: in a vector they would lose precision and move the edges.
static func strip(m: Models.Mesher, track: RallyTrack, span: Vector2, across: Vector3, color: Color) -> void:
	m.quad([on_road(track, span.x, across.x, across.z), on_road(track, span.y, across.x, across.z),
		on_road(track, span.y, across.y, across.z), on_road(track, span.x, across.y, across.z)], color)
