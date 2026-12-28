## The leaves a car knocks out of the hedge: one burst at the hedge beside each wall hit. It goes by the race's time,
## so a pause freezes it. One fixed pool, made before the race, serves all cars.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const Models := preload("res://scripts/models.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const CarEdges := preload("res://scripts/rally/rally_car_edges.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceMap := preload("res://scripts/race/race_map.gd")
const Town := preload("res://scripts/race/race_town_loop_b.gd")
const Pool := preload("res://scripts/race/race_dirt_pool.gd")

const LEAVES_A_BURST := 22
## Room for two bursts of a car: a second hit can come before the first has gone.
const LEAVES_A_CAR := 2 * LEAVES_A_BURST
const LIFE_S := 0.9
## Long enough to read as a leaf from the big screen's height, in the car's units.
const LEAF_UNITS := 0.9
## Well over the hedge's top, about the height of the car's sides, so the car does not hide the burst.
const FROM_UP_UNITS := 1.0
const GRAVITY_UNITS_PER_S2 := 9.0
const FLUTTER_RAD_PER_S := 7.0
## Darker than the pale lawn so a leaf over it is seen, two greens so that a turning leaf flickers.
const LEAF_LIGHT := Color("#72b33a")
const LEAF_DARK := Color("#38752a")

var many: MultiMeshInstance3D

var _pool: Pool
var _bodies: Dictionary[String, Node3D]
## By car, in the bodies' order: the wall hits seen so far, -1 before a race's first picture.
var _seen := PackedInt32Array()
var _thrown := 0


func _init(kit: Kit, parent: Node, bodies: Dictionary[String, Node3D]) -> void:
	_bodies = bodies
	_seen.resize(bodies.size())
	var none: Array[Transform3D] = []
	var drawn := kit.multi(kept_leaf(), "Leaves", none, false, parent)
	_pool = Pool.new(drawn, _kind(), LEAVES_A_CAR * bodies.size())
	many = _pool.many
	clear()


## A new race: nothing is out.
func clear() -> void:
	_pool.clear()
	_seen.fill(-1)


## One picture at the race's time `now`.
func update(session: RaceSession, now: float) -> void:
	var at := -1
	for id: String in _bodies:
		at += 1
		if not session.sim.cars.has(id):
			continue
		var car: RallyCar = session.sim.cars[id]
		if _seen[at] >= 0 and car.edges.wall_hits > _seen[at]:
			_burst(session.sim.track, car.edges, _bodies[id].transform.basis.get_scale().x, now)
		_seen[at] = car.edges.wall_hits
	_pool.draw(now)


# The touching point is in the hedge beside the spot where the car met the wall; the leaves fly up and out of it.
func _burst(track: RallyTrack, edges: CarEdges, car_scale: float, now: float) -> void:
	var progress := track.nearest_progress(edges.wall_hit_x, edges.wall_hit_y)
	var spot: RallyVec = track.point_beside(progress, edges.wall_hit_side * Town.HEDGE_OUT_TILES)
	var from := RaceMap.to_world(track, spot.x, spot.y, FROM_UP_UNITS)
	var tangent: RallyVec = track.tangent_at(progress)
	var along := Vector3(tangent.x, 0.0, tangent.y)
	# From the road toward the wall: most leaves fly on over the hedge, where the car is not in their way.
	var outward := Vector3(-tangent.y, 0.0, tangent.x) * edges.wall_hit_side
	for i in LEAVES_A_BURST:
		_thrown += 1
		var way := outward * lerpf(-0.5, 4.0, _chance(0.618)) + along * lerpf(-4.5, 4.5, _chance(0.755))
		way.y = lerpf(4.0, 7.5, _chance(0.57))
		var turned := Basis.from_euler(Vector3(lerpf(-0.8, 0.8, _chance(0.303)), TAU * _chance(0.414),
			lerpf(-0.8, 0.8, _chance(0.233))))
		var size := LEAF_UNITS * car_scale * lerpf(0.75, 1.25, _chance(0.871))
		_pool.add(from, way * car_scale, turned.scaled(Vector3.ONE * size), now)


# A spread of values 0..1 that is the same in every run.
func _chance(step: float) -> float:
	return fposmod(_thrown * step, 1.0)


## The leaf's mesh, made once and kept.
static func kept_leaf() -> ArrayMesh:
	return Kept.mesh(&"leaf", _leaf)


# A pointed leaf 1 long along x, its two halves in two greens.
static func _leaf() -> ArrayMesh:
	var m := Models.Mesher.new()
	var stem := Vector3(-0.5, 0.0, 0.0)
	var tip := Vector3(0.5, 0.0, 0.0)
	for side: float in [-1.0, 1.0]:
		var color := LEAF_LIGHT if side < 0.0 else LEAF_DARK
		var near_stem := Vector3(-0.22, 0.0, 0.27 * side)
		var near_tip := Vector3(0.12, 0.0, 0.27 * side)
		m.flat(stem, near_stem, near_tip, color, Vector3.UP)
		m.flat(stem, near_tip, tip, color, Vector3.UP)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m.mesh(material)


static func _kind() -> Pool.Kind:
	var out := Pool.Kind.new()
	out.node_name = "Leaves"
	out.places_a_car = LEAVES_A_CAR
	out.life_s = LIFE_S
	out.gravity = GRAVITY_UNITS_PER_S2
	out.goes_from = 0.7
	out.shrinks = true
	out.floor_up = 0.08
	out.flutter_rad_per_s = FLUTTER_RAD_PER_S
	return out
