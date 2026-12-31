## A boost pad is a square wherever it lies, in a bend too, and lies where the rules look for it.
extends "res://tests/case.gd"

const Kit := preload("res://scripts/speed_kit.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")

const ORANGE := Color("#f08a24")


# The pads' corners as the race's own road mesh has them, six for each pad.
func _corners(track: RallyTrack) -> PackedVector3Array:
	var root := Node3D.new()
	Scenery.new(Kit.new(), track).build(root)
	var out := PackedVector3Array()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			if arrays[Mesh.ARRAY_COLOR] == null:
				continue
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in points.size():
				if colors[i].to_html(false) == ORANGE.to_html(false) and absf(points[i].y - 0.07) < 0.001:
					out.append(points[i])
	root.free()
	return out


func test_every_pad_is_a_square_where_the_rules_have_it() -> void:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var points := _corners(track)
	var side := 2.0 * Rules.ITEM_PICKUP_RADIUS_TILES * Map.UNITS_PER_TILE
	var pads := 0
	for item: ItemSpec in track.items:
		if item.kind != ItemSpec.Kind.PAD:
			continue
		pads += 1
		var middle := Map.on_road(track, item.progress, item.lateral, 0.07)
		var own: Array[Vector3] = []
		for p in points:
			if p.distance_to(middle) < side and not own.any(func(q: Vector3) -> bool: return q.is_equal_approx(p)):
				own.append(p)
		eq(own.size(), 4, "pad %d: corners" % pads)
		for p in own:
			check(absf(p.distance_to(middle) - side * sqrt(0.5)) < 0.01, "pad %d: a corner %.2f from its middle" % [
				pads, p.distance_to(middle)])
			var beside := own.filter(func(q: Vector3) -> bool: return absf(q.distance_to(p) - side) < 0.01)
			eq(beside.size(), 2, "pad %d: two sides of full length at each corner" % pads)
	check(pads >= 3, "the track has pads: %d" % pads)
