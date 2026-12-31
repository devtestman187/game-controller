## The boost pads on the road: each a flat square with two arrows pointing on, straight in a bend too.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const Map := preload("res://scripts/race/race_map.gd")

const COLOR := Color("#f08a24")
## In units over the ground, the arrows over the pad.
const HIGH := 0.07
const ARROWS_HIGH := 0.1
## A pad is as big as the rules' reach for it.
const REACH := Rules.ITEM_PICKUP_RADIUS_TILES


static func add_all(m: Models.Mesher, track: RallyTrack) -> void:
	for item: ItemSpec in track.items:
		if item.kind == ItemSpec.Kind.PAD:
			_add(m, place(track, item))


## Where a pad lies, in world units: x along the road, z across it to the right. It points from where the road meets
## its back to where the road leaves its front.
static func place(track: RallyTrack, item: ItemSpec) -> Transform3D:
	var from := Map.on_road(track, item.progress - REACH, item.lateral, 0.0)
	var to := Map.on_road(track, item.progress + REACH, item.lateral, 0.0)
	var along := (to - from).normalized()
	return Transform3D(Basis(along, Vector3.UP, Vector3(-along.z, 0.0, along.x)),
		Map.on_road(track, item.progress, item.lateral, 0.0))


static func _add(m: Models.Mesher, at: Transform3D) -> void:
	_quad(m, at, HIGH, [Vector2(-REACH, -REACH), Vector2(REACH, -REACH), Vector2(REACH, REACH),
		Vector2(-REACH, REACH)], COLOR)
	for k in 2:
		var from := -REACH + 0.08 + k * 0.36
		for wing: float in [-0.3, 0.3]:
			_quad(m, at, ARROWS_HIGH, [Vector2(from + 0.28, 0.0), Vector2(from + 0.1, wing), Vector2(from, wing),
				Vector2(from + 0.16, 0.0)], Kit.WHITE)


# Corners in tiles along the pad (x) and across it (y).
static func _quad(m: Models.Mesher, at: Transform3D, high: float, corners: Array[Vector2], color: Color) -> void:
	var out: Array[Vector3] = []
	for c in corners:
		out.append(at * Vector3(c.x * Map.UNITS_PER_TILE, high, c.y * Map.UNITS_PER_TILE))
	m.quad(out, color)
