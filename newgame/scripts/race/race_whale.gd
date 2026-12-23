## The toy whale in its pool on loop_b's wide lawn (the approved picture W2): at rest it bobs, its wind-up key turns,
## and a small spout falls in rings. It jumps for the race's laps and finish (race_whale_acts.gd). It moves only by
## the picture's step: no clock, no chance.
extends Node3D

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Town := preload("res://scripts/speed_town.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Shapes := preload("res://scripts/race/race_whale_mesh.gd")
const Acts := preload("res://scripts/race/race_whale_acts.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")

## The pool's middle on the board, in tiles.
const SPOT := Vector2(12.7, 7.65)
## Smaller than the sketch, so that a jump and a high spout stay below the road behind.
const SIZE := 0.9
## The whale looks toward the sofa, turned a little so that its tail shows.
const TURN_RAD := -0.42
const ASIDE := Vector3(0.3, 0, -0.1)
const TURN_BACK_UNITS := 0.75
const BOB_UNITS := 0.1
const BOB_S := 3.0
const KEY_TURN_S := 6.0
const KEY_SEAT := Vector3(-0.66, 0.66, -0.36)
const KEY_LEAN_RAD := 0.45
## A whole jump and spout may use at most this many drops.
const DROPS_MOST := 120
## A MultiMesh's buffer holds a place as three rows of four numbers, and a drop's color as one more.
const PLACE_ROWS := 3
const DROP_ROWS := 4
const BLOWHOLE := Vector3(0, 0.95, -0.12)
## The spout at rest: how high over the blowhole it opens, and how much its arcs rise above a straight fall.
const SPOUT_UNITS := 1.5
const ARC_LIFT_UNITS := 0.9
const JET_DROPS := 6
const ARC_DROPS := 14
const JET_WIDTH := 0.47
const ARC_WIDTH := 0.31
## For each kind of act: how high the whale jumps, and how much higher than at rest the spout opens.
const JUMP_UNITS: Array[float] = [0.0, 1.3, 0.8]
const BIG_UNITS: Array[float] = [0.0, 1.2, 1.15]
## How much thicker the water and its foam are with the spout wide open, and how much higher the arcs rise.
const BIG_WIDTH := 0.9
const BIG_LIFT_UNITS := 0.5
## With the spout wide open the arcs land this much farther out, toward the pool's rim.
const BIG_REACH_UNITS := 0.65
## The celebration's confetti of water: round drops in the winner's color that fall in columns from the spout's head.
## The columns stand farther apart than the largest drop is wide, so that no two drops ever run together. For each:
## its place beside the head, how far toward the camera, and how far down its first drop starts (in gaps between two
## drops), uneven so that the drops make no rows.
const WINNER_X: Array[float] = [-4.4, -3.45, -2.45, -1.5, -0.55, 0.45, 1.45, 2.4, 3.4, 4.35]
const WINNER_Z: Array[float] = [0.7, 1.3, 0.9, 1.6, 1.1, 0.6, 1.4, 0.8, 1.5, 1.0]
const WINNER_START: Array[float] = [0.0, 0.55, 0.2, 0.8, 0.35, 0.95, 0.6, 0.1, 0.75, 0.4]
const WINNER_SIZES: Array[float] = [0.62, 0.74, 0.52, 0.68]
const WINNER_PER_COLUMN := 3
## A drop comes this much toward the camera as it falls: the camera looks down, which would close the gaps.
const WINNER_FORWARD_UNITS := 1.2
const WINNER_FALLS_PER_S := 0.4
## The drops are gone this high over the water.
const WINNER_END_UNITS := 0.7
## A drop is this many times longer along its way than across.
const DROP_LONG := 3.3
## Drops a second that leave the blowhole in each stream.
const DROPS_PER_S := 7.0
## Where the arcs land, round the pool: two at each side, so that the face stays clear.
const LANDS_DEG: Array[float] = [163.0, 196.0, 17.0, -14.0]
## The foam at the head of the spout: place beside it and size.
const FOAM: Array[Vector4] = [Vector4(0, 0.05, 0, 0.9), Vector4(0.56, -0.08, 0.1, 0.56),
	Vector4(-0.54, -0.12, 0.12, 0.6), Vector4(0.14, 0.48, 0, 0.52)]
## The key is this much larger than its plain shape, to be read from a sofa.
const KEY_SIZE := 1.15
const RINGS_PER_LAND := 2
const RING_UNITS := 0.62
const RINGS_PER_S := 0.7
const RING_Y := Shapes.WATER_Y + 0.04
## The four little bushes set out round the pool: angles in half turns, and how far past the water.
const BUSH_TURNS: Array[float] = [0.19, 0.81, 1.19, 1.81]
const BUSH_PAST := Vector2(1.25, 0.85)
const BUSH_SIZE := 0.62

## Where the drops, the rings and the bushes stand, in the fountain's own units.
var drop_places: Array[Transform3D] = []
var ring_places: Array[Transform3D] = []
var bush_places: Array[Transform3D] = []
## Each drop's color, in the order of the drops.
var drop_colors: Array[Color] = []

var _whale := Node3D.new()
var _key: MeshInstance3D
var _drops: MultiMeshInstance3D
var _rings: MultiMeshInstance3D
var _time_s := 0.0
var _acts := Acts.new()
var _winner_color := Color.WHITE
## The two MultiMeshes' buffers, a row of four numbers at a time: three rows for each place, and for a drop a fourth
## for its color. Each is written whole, once a picture.
var _drop_rows := PackedVector4Array()
var _ring_rows := PackedVector4Array()
## The place in the drops that the spout fills next.
var _next_drop := 0


## Adds the fountain to the parent on the track that has one; returns it, or null on another track.
static func for_track(kit: Kit, track: RallyTrack, parent: Node) -> Node3D:
	if track.id != "loop_b":
		return null
	var out: Node3D = new(kit, track)
	parent.add_child(out)
	return out


func _init(kit: Kit, track: RallyTrack) -> void:
	name = "Fountain"
	position = Map.to_world(track, SPOT.x, SPOT.y)
	scale = Vector3.ONE * SIZE
	_whale.name = "Whale"
	_whale.transform = Transform3D(Basis(Vector3.UP, TURN_RAD),
		Basis(Vector3.UP, TURN_RAD) * ASIDE + Vector3.UP * Shapes.WHALE_HEIGHT)
	_build_still(kit)
	add_child(_whale)
	var body := Models.Mesher.new()
	Shapes.body(body)
	kit.instance(body.mesh(kit.material), "Body", false, _whale)
	var key := Models.Mesher.new()
	Shapes.key(key)
	_key = kit.instance(key.mesh(kit.material), "Key", false, _whale)
	_key.position = Shapes.on_skin(KEY_SEAT) - Vector3(0, 0.2, 0)
	_build_water(kit)
	_pose()


## Moves everything on by the time since the last picture, acting on what the race has come to. `looks` are its cars'.
func update(step_s: float, session: RaceSession, looks: Array[CarLook]) -> void:
	_time_s += step_s
	_acts.step(step_s, session)
	for look in looks:
		if look.id == _acts.winner:
			_winner_color = Kit.COLORS[look.color]
	_pose()


func _build_still(kit: Kit) -> void:
	var m := Models.Mesher.new()
	Shapes.pool(m)
	Shapes.collar(m, _whale.position)
	kit.instance(m.mesh(kit.material), "Pool", false, self)
	for turn in BUSH_TURNS:
		var at := Vector3(cos(turn * PI), 0, sin(turn * PI))
		at *= Vector3(Shapes.POOL.x + BUSH_PAST.x, 0, Shapes.POOL.y + BUSH_PAST.y)
		bush_places.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * BUSH_SIZE), at))
	kit.multi(Town.bush_mesh(kit), "PoolBushes", bush_places, false, self)


func _build_water(kit: Kit) -> void:
	var painted: StandardMaterial3D = kit.material.duplicate()
	painted.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var drop := Models.Mesher.new()
	Shapes.drop(drop)
	var room: Array[Transform3D] = []
	room.resize(DROPS_MOST)
	room.fill(Transform3D.IDENTITY)
	_drops = kit.multi(drop.mesh(painted), "Drops", room, false, self)
	# Colors can only be turned on while there are no instances.
	_drops.multimesh.instance_count = 0
	_drops.multimesh.use_colors = true
	_drops.multimesh.instance_count = DROPS_MOST
	var ring := Models.Mesher.new()
	Shapes.ring(ring)
	ring_places.resize(LANDS_DEG.size() * RINGS_PER_LAND)
	room.resize(ring_places.size())
	_rings = kit.multi(ring.mesh(kit.material), "Rings", room, false, self)
	_drop_rows.resize(DROPS_MOST * DROP_ROWS)
	_ring_rows.resize(ring_places.size() * PLACE_ROWS)


func _pose() -> void:
	_whale.position.y = Shapes.WHALE_HEIGHT + BOB_UNITS * sin(TAU * _time_s / BOB_S) \
		+ JUMP_UNITS[_acts.kind] * _acts.jump()
	_whale.basis = Basis(Vector3.UP, TURN_RAD + _acts.turn_rad())
	# Turned round, the tail would reach over the curb in front: the whale draws back while it turns.
	var back := TURN_BACK_UNITS * (1.0 - cos(_acts.turn_rad())) / 2.0
	_whale.position.z = (Basis(Vector3.UP, TURN_RAD) * ASIDE).z - back
	var spin := Basis(Vector3.UP, 0.35 + TAU * _time_s / KEY_TURN_S)
	_key.basis = (Basis(Vector3.BACK, KEY_LEAN_RAD) * spin).scaled_local(Vector3.ONE * KEY_SIZE)
	_pose_spout()
	_pose_rings()
	_write_water()


func _write_water() -> void:
	for i in drop_places.size():
		var at := i * DROP_ROWS
		_put_place(_drop_rows, at, drop_places[i])
		var color := drop_colors[i]
		_drop_rows[at + PLACE_ROWS] = Vector4(color.r, color.g, color.b, color.a)
	_drops.multimesh.visible_instance_count = drop_places.size()
	_drops.multimesh.buffer = _drop_rows.to_byte_array().to_float32_array()
	for i in ring_places.size():
		_put_place(_ring_rows, i * PLACE_ROWS, ring_places[i])
	_rings.multimesh.buffer = _ring_rows.to_byte_array().to_float32_array()


# A place as a buffer holds it: its three rows, from `at` on.
static func _put_place(rows: PackedVector4Array, at: int, place: Transform3D) -> void:
	var basis := place.basis
	var origin := place.origin
	rows[at] = Vector4(basis.x.x, basis.y.x, basis.z.x, origin.x)
	rows[at + 1] = Vector4(basis.x.y, basis.y.y, basis.z.y, origin.y)
	rows[at + 2] = Vector4(basis.x.z, basis.y.z, basis.z.z, origin.z)


func _pose_spout() -> void:
	var hole := _whale.transform * Shapes.on_skin(BLOWHOLE)
	var open := _acts.open()
	var head := hole + Vector3.UP * (SPOUT_UNITS + BIG_UNITS[_acts.kind] * open)
	var thick := 1.0 + BIG_WIDTH * open
	# Closed, the spout's confetti has no size: nothing of it is worked out.
	var celebrating := _acts.kind == Acts.Kind.CELEBRATION and open > 0.0
	var water := FOAM.size() + JET_DROPS + LANDS_DEG.size() * ARC_DROPS
	drop_places.resize(water + (WINNER_X.size() * WINNER_PER_COLUMN if celebrating else 0))
	drop_colors.resize(drop_places.size())
	drop_colors.fill(Shapes.DROP_MIDDLE)
	_next_drop = 0
	for foam in FOAM:
		var size := Basis.IDENTITY.scaled(Vector3.ONE * foam.w * thick)
		drop_places[_next_drop] = Transform3D(size, head + Vector3(foam.x, foam.y, foam.z) * thick)
		_next_drop += 1
	_stream(hole, head, 0.0, JET_WIDTH * thick, JET_DROPS)
	for i in LANDS_DEG.size():
		var lift := ARC_LIFT_UNITS + BIG_LIFT_UNITS * open
		_stream(head, _land(i), lift, ARC_WIDTH * thick, ARC_DROPS)
	if celebrating:
		_pose_confetti(_next_drop, head)


# Fills the drops from place `k` on with the winner's confetti, which grows and shrinks with the spout.
func _pose_confetti(k: int, head: Vector3) -> void:
	var end := Shapes.WATER_Y + WINNER_END_UNITS
	for column in WINNER_X.size():
		for j in WINNER_PER_COLUMN:
			var start := (j + WINNER_START[column]) / WINNER_PER_COLUMN
			var fallen := fposmod(start + _time_s * WINNER_FALLS_PER_S, 1.0)
			var forward := head.z + WINNER_Z[column] + WINNER_FORWARD_UNITS * fallen
			var at := Vector3(head.x + WINNER_X[column], lerpf(head.y, end, fallen), forward)
			# Small where it appears and where it goes, so that none pops.
			var shown := clampf(minf(fallen, 1.0 - fallen) * 8.0, 0.0, 1.0) * _acts.open()
			var wide := WINNER_SIZES[(column + j * 2) % WINNER_SIZES.size()] * shown
			drop_places[k] = Transform3D(Basis.from_scale(Vector3.ONE * wide), at)
			drop_colors[k] = _winner_color
			k += 1


# Fills the next `count` drops along the arc thrown from `from` to `to`.
func _stream(from: Vector3, to: Vector3, lift: float, width: float, count: int) -> void:
	# What all drops of one stream share is worked out once.
	var moved := _time_s * DROPS_PER_S
	var way := to - from
	var rise := lift * 4.0
	for i in count:
		var u := fposmod((i + moved) / count, 1.0)
		var at := from + way * u
		at.y += rise * u * (1.0 - u)
		var along := Vector3(way.x, way.y + rise * (1.0 - 2.0 * u), way.z).normalized()
		# Square to the way and to the sofa's side of it.
		var side := Vector3(along.y, -along.x, 0.0)
		side = side.normalized() if side.length_squared() > 0.0025 else Vector3.RIGHT
		# Thin where it leaves, full on the way, every other one a little thinner.
		var wide := width * (0.8 if i % 2 == 1 else 1.0) * clampf(u * 6.0 + 0.45, 0.0, 1.0)
		var basis := Basis(side * wide, along * wide * DROP_LONG, side.cross(along).normalized() * wide)
		drop_places[_next_drop] = Transform3D(basis, at)
		_next_drop += 1


func _land(i: int) -> Vector3:
	var a := deg_to_rad(LANDS_DEG[i])
	var out := BIG_REACH_UNITS * _acts.open()
	return Vector3(cos(a) * (Shapes.POOL.x - 0.95 + out), Shapes.WATER_Y, sin(a) * (Shapes.POOL.y - 0.7 + out))


func _pose_rings() -> void:
	for i in ring_places.size():
		var land := _land(i / RINGS_PER_LAND)
		var u := fposmod(_time_s * RINGS_PER_S + float(i % RINGS_PER_LAND) / RINGS_PER_LAND, 1.0)
		var size := RING_UNITS * (0.25 + u * 0.9)
		var basis := Basis.from_scale(Vector3(size, (1.0 - u) * 1.6 + 0.05, size))
		ring_places[i] = Transform3D(basis, Vector3(land.x, RING_Y, land.z))
