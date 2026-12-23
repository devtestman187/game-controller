## No prop on loop_b's ground where a car goes. Every standing thing of the built scene (the town, the whale's pool and
## its bushes, the rabbit's sign) is held against the drawn car at full depth on both sides, all round the loop.
##
## A house stands behind the hedge, which no car passes: all of it must be farther out than the hedge, at a wall.
##
## Full depth: the car's middle at half the road plus the rule's depth (0 at a wall) from the road's middle. The car is
## its drawn body, a box along the road's direction there, since the strip's end turns the nose along the road; so it
## swings out at bends as the drawn car does. The hedge is not a prop: it is the wall a car touches.
extends "res://tests/case.gd"

const Scenery := preload("res://scripts/race/race_scenery.gd")
const Pieces := preload("res://scripts/race/race_pieces.gd")
const Whale := preload("res://scripts/race/race_whale.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## A tile is 3.2 units and loop_b's board 18 by 12 tiles.
const UNITS := 3.2
const MIDDLE := Vector2(9.0, 6.0)
const ROAD_HALF := 1.0
## The drawn car at the race's 1.15: the wheels' outer face is 0.43 tiles from its middle; its wind-up key, the part
## that reaches farthest, 2.4 units of the model, 2.4 * 1.15 / 3.2 = 0.86 tiles.
const CAR_HALF_WIDE := 0.43
const CAR_HALF_LONG := 0.86
const STEP_TILES := 0.1
## The hedge's middle stands this far out from the road's middle.
const HEDGE_OUT := 1.29
## Lower than this is shade or paving lying on the ground, not a thing.
const SHADE_TOP := 0.1
## 19 houses, 39 trees of the woods and row, 9 bushes at the bottom, the sign at both its crossings, the pool and its
## 4 bushes; the trees at the inner bends and in the notch may be fewer than they were, but not under 10.
const LEAST_CHECKED := 85
## Everything the scene is made of, so that a new prop can't be missed. Road, ramps and bolts are driven over.
const KNOWN: Array[String] = ["Houses0", "Houses1", "Houses2", "Houses3", "Trees", "Bushes", "Standing", "Ramps",
	"Rabbit", "RabbitSign", "Fountain"]


## A standing thing: a name, its ground places in board tiles, and the radius round each.
class Thing:
	var label := ""
	var middle := Vector2.ZERO
	var spots := PackedVector2Array()
	var radius := 0.0


func _track() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


func _tile(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) / UNITS + MIDDLE


func _standing_points(mesh: Mesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in points:
		if p.y > SHADE_TOP:
			out.append(p)
	return out


# A round thing: one place, and the farthest its drawn body reaches round it.
func _round(label: String, mesh: Mesh, at: Transform3D) -> Thing:
	var out := Thing.new()
	out.label = label
	out.middle = _tile(at.origin)
	out.spots.append(out.middle)
	for p in _standing_points(mesh):
		out.radius = maxf(out.radius, _tile(at * p).distance_to(out.middle))
	return out


# A thing that is not round (a house, the pool): every drawn point counts by itself.
func _shaped(label: String, mesh: Mesh, at: Transform3D) -> Thing:
	var out := Thing.new()
	out.label = label
	out.middle = _tile(at.origin)
	for p in _standing_points(mesh):
		out.spots.append(_tile(at * p))
	return out


func _town_things(board: Node3D) -> Array[Thing]:
	var out: Array[Thing] = []
	var all := Scenery.LoopBTown.places(_track())
	for node_name: String in all:
		var mesh := (board.find_child(node_name, false, false) as MultiMeshInstance3D).multimesh.mesh
		for at: Transform3D in all[node_name]:
			var house := node_name.begins_with("Houses")
			out.append(_shaped(node_name, mesh, at) if house else _round(node_name, mesh, at))
	return out


func _pool_things(fountain: Node3D) -> Array[Thing]:
	var pool := fountain.find_child("Pool", false, false) as MeshInstance3D
	var out: Array[Thing] = [_shaped("Pool", pool.mesh, fountain.transform)]
	var bushes := fountain.find_child("PoolBushes", false, false) as MultiMeshInstance3D
	for at: Transform3D in (fountain as Whale).bush_places:
		out.append(_round("PoolBush", bushes.multimesh.mesh, fountain.transform * at))
	return out


# The sign as the race places it, at a crossing from each side of the road.
func _sign_things(pieces: Pieces) -> Array[Thing]:
	var players: Array[RacePlayer] = [RacePlayer.new("s0", 0)]
	var options := Options.new()
	options.track_id = "loop_b"
	var sim := RaceSession.new(options, 1, players).sim
	var out: Array[Thing] = []
	# A new race keeps the rabbit away until the start is over.
	sim.world.rabbit.come_back(-INF)
	for k in 2:
		var time: float = sim.world.rabbit.start_of(k) - 0.5 * Rules.RABBIT_WARN_S
		pieces.place(sim, "", time)
		check(pieces.sign_post.visible, "no sign before crossing %d" % k)
		out.append(_round("RabbitSign", pieces.sign_post.mesh, pieces.sign_post.transform))
	return out


func _things() -> Array[Thing]:
	var board := Node3D.new()
	var kit := Kit.new()
	Scenery.new(kit, _track()).build(board)
	var pieces := Pieces.new(kit, _track(), board)
	var fountain := Whale.for_track(kit, _track(), board)
	for child in board.get_children():
		var known := String(child.name) in KNOWN or String(child.name).begins_with("Bolt")
		check(known, "a thing this test does not look at: %s" % child.name)
	var out := _town_things(board)
	out.append_array(_pool_things(fountain))
	out.append_array(_sign_things(pieces))
	board.free()
	return out


# The car boxes at full depth: (middle x, middle y, along x, along y), every STEP_TILES on each side.
func _cars() -> Array[Vector4]:
	var track := _track()
	var edges := RallyEdges.of(track) as RallyEdges
	var out: Array[Vector4] = []
	for step in ceili(track.length() / STEP_TILES):
		var progress := step * STEP_TILES
		var along := track.tangent_at(progress)
		for side: float in [-1.0, 1.0]:
			# At the road's edge too: a car on its way out covers the ground between the road and the full depth.
			for out_tiles: float in [ROAD_HALF, ROAD_HALF + edges.depth(side, progress)]:
				var at := track.point_beside(progress, side * out_tiles)
				out.append(Vector4(at.x, at.y, along.x, along.y))
	return out


# How far the spot is from the car's body, in tiles; 0 under it.
func _gap(car: Vector4, spot: Vector2) -> float:
	var off := spot - Vector2(car.x, car.y)
	var along := Vector2(car.z, car.w)
	var past := Vector2(absf(off.dot(along)) - CAR_HALF_LONG, absf(off.cross(along)) - CAR_HALF_WIDE)
	return past.max(Vector2.ZERO).length()


# How far the thing reaches into the nearest car, in tiles; 0 or less when every car is clear of it.
func _into(cars: Array[Vector4], thing: Thing) -> float:
	var worst := -INF
	for spot in thing.spots:
		var reach := CAR_HALF_LONG + CAR_HALF_WIDE + thing.radius
		for car in cars:
			if absf(car.x - spot.x) > reach or absf(car.y - spot.y) > reach:
				continue
			var gap := _gap(car, spot)
			# Under a car, a shaped thing's point counts by how far inside it lies.
			worst = maxf(worst, thing.radius - gap if gap > 0.0 else thing.radius + 0.001)
	return worst


# How far the house's nearest point comes inside the hedge's line; 1 when it stands where the grass is.
func _inside_the_hedge(thing: Thing) -> float:
	var track := _track()
	var progress := track.nearest_progress(thing.middle.x, thing.middle.y)
	var side := signf(track.lateral_offset(thing.middle.x, thing.middle.y))
	if (RallyEdges.of(track) as RallyEdges).kind(side, progress) != RallyEdges.Kind.WALL:
		return 1.0
	var nearest := INF
	for spot in thing.spots:
		nearest = minf(nearest, track.distance_to_centerline(spot.x, spot.y))
	return HEDGE_OUT - nearest


func test_a_car_at_full_depth_is_clear_of_every_prop() -> void:
	var things := _things()
	var cars := _cars()
	check(cars.size() >= 800, "only %d car places" % cars.size())
	check(things.size() >= LEAST_CHECKED, "only %d things were looked at" % things.size())
	var names: Dictionary[String, int] = {}
	var hit: Array[String] = []
	for thing in things:
		names[thing.label] = names.get(thing.label, 0) + 1
		var into := _inside_the_hedge(thing) if thing.label.begins_with("Houses") else _into(cars, thing)
		if into > 0.0:
			var sketch := thing.middle - Scenery.LoopBTown.LoopB.SHIFT
			hit.append("%s at (%.2f, %.2f) %.2f in" % [thing.label, sketch.x, sketch.y, into])
	print("props checked: %s" % names)
	check(hit.is_empty(), "%d of %d props are where a car goes: %s" % [hit.size(), things.size(), "; ".join(hit)])
