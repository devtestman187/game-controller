## The race's game pieces: the bolts, and the rabbit with its warning sign.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Props := preload("res://scripts/speed_props.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallyRabbit := preload("res://scripts/rally/rally_rabbit.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const RallyEdges := preload("res://scripts/rally/rally_edges.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Map := preload("res://scripts/race/race_map.gd")

## Where the rabbit waits and ends up: beside the road, past the curb.
const WAIT_TILES := 1.45
## The sign stands this far before the crossing, so that a car sees it in time.
const SIGN_BEFORE_TILES := 1.0
## Where the road has edges (loop_b) the sign stands behind the hedge, whichever way the rabbit goes. Little room is
## left there before the screen's edge, so it is a little smaller, its middle past a car at the wall (1.43 tiles out)
## by its half width (0.8 * 0.44 = 0.35), and nearer the crossing, where the picture is a little wider.
const SIGN_BEHIND_WALL_TILES := 1.81
const SIGN_BEHIND_WALL_SCALE := 0.8
const SIGN_BEHIND_WALL_BEFORE_TILES := 0.4
const HOP_HEIGHT := 0.8
const HOPS_PER_S := 3.0

## Bolts by their place in the track's item list.
var bolts: Dictionary[int, MeshInstance3D] = {}
var rabbit: MeshInstance3D
var sign_post: MeshInstance3D
# The taken list the bolts' visibility was set from.
var _shown_taken: Array[int] = []


func _init(kit: Kit, track: RallyTrack, parent: Node) -> void:
	var mesh := Props.bolt_mesh(kit)
	for i in track.items.size():
		var item := track.items[i]
		if item.kind != ItemSpec.Kind.BOLT:
			continue
		var bolt := kit.instance(mesh, "Bolt%d" % i, false, parent)
		bolt.position = Map.on_road(track, item.progress, item.lateral, 0.0)
		bolts[i] = bolt
	rabbit = kit.instance(Props.rabbit_mesh(kit), "Rabbit", false, parent)
	sign_post = kit.instance(_sign_mesh(kit), "RabbitSign", false, parent)
	rabbit.visible = false
	sign_post.visible = false


## bolts_of is the car whose collected bolts are gone; "" shows them all, for a screen that several players share.
## at_s is the race's time of the picture being drawn, between two steps; with none it is the rules' own.
func place(sim: RallySim, bolts_of := RaceSession.PLAYER_ID, at_s := -1.0) -> void:
	var none: Array[int] = []
	var taken := none if bolts_of == "" else sim.car_items[bolts_of].taken_items()
	# The same list means nothing changed (and a new race's car has lists of its own).
	if not is_same(taken, _shown_taken):
		_shown_taken = taken
		for i: int in bolts:
			bolts[i].visible = not taken.has(i)
	_place_rabbit(sim, sim.time_s if at_s < 0.0 else at_s)


func _place_rabbit(sim: RallySim, time: float) -> void:
	var schedule: RallyRabbit = sim.world.rabbit
	var warned := schedule.warning_at(time)
	var crossing := schedule.active_at(time)
	rabbit.visible = warned or crossing
	sign_post.visible = rabbit.visible
	if not rabbit.visible:
		return
	# Which crossing this is; it goes to the right and back to the left in turn.
	var k := floori((time + Rules.RABBIT_WARN_S - schedule.first_start_s) / Rules.RABBIT_PERIOD_S)
	var way := 1.0 if k % 2 == 0 else -1.0
	var share := (time - schedule.start_of(k)) / Rules.RABBIT_CROSS_S if crossing else 0.0
	var at := sim.track.rabbit_progress
	var spot := Map.on_road(sim.track, at, way * lerpf(-WAIT_TILES, WAIT_TILES, share), 0.0)
	var right := Map.on_road(sim.track, at, 1.0, 0.0) - Map.on_road(sim.track, at, 0.0, 0.0)
	var hop := absf(sin(time * PI * HOPS_PER_S)) * HOP_HEIGHT
	# The mesh looks toward +Z, so it looks back along -Z of the basis.
	rabbit.transform = Transform3D(Basis.looking_at(-right * way), spot + Vector3.UP * hop)
	var tangent := sim.track.tangent_at(at)
	var turn := Basis.looking_at(Vector3(tangent.x, 0, tangent.y))
	# Across from where the rabbit starts, or behind the outer side's hedge.
	if RallyEdges.of(sim.track) == null:
		sign_post.transform = Transform3D(turn, Map.on_road(sim.track, at - SIGN_BEFORE_TILES, -way * WAIT_TILES, 0.0))
		return
	sign_post.transform = Transform3D(turn.scaled(Vector3.ONE * SIGN_BEHIND_WALL_SCALE),
		Map.on_road(sim.track, at - SIGN_BEHIND_WALL_BEFORE_TILES, -SIGN_BEHIND_WALL_TILES, 0.0))


# A yellow warning triangle with "!" on a post, facing +Z (toward the cars that come).
static func _sign_mesh(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.cylinder(Vector3(0, 1.0, 0), Vector3(0.12, 0.12, 2.0), Kit.INK, 6)
	m.flat(Vector3(-1.4, 1.8, 0.1), Vector3(1.4, 1.8, 0.1), Vector3(0, 4.2, 0.1), Color("#d63031"), Vector3.BACK)
	m.flat(Vector3(-1.0, 2.04, 0.14), Vector3(1.0, 2.04, 0.14), Vector3(0, 3.75, 0.14), Color("#ffd23f"),
		Vector3.BACK)
	m.box(Vector3(0, 2.85, 0.16), Vector3(0.22, 0.75, 0.04), Kit.INK)
	m.box(Vector3(0, 2.28, 0.16), Vector3(0.22, 0.22, 0.04), Kit.INK)
	return m.mesh(kit.material)
