## The toy whale in its pool on loop_b's wide lawn (the approved picture W2): at rest it bobs, its wind-up key turns,
## and a small spout falls in rings. It jumps for the race's laps and finish (race_whale_acts.gd). It moves only by
## the picture's step: no clock, no chance.
extends Node3D

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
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
const BUSH_TURNS: Array[float] = [0.16, 0.84, 1.19, 1.81]
const BUSH_PAST := Vector2(1.25, 0.85)
const BUSH_SIZE := 0.62

## Where the drops, the rings and the bushes stand, in the fountain's own units. The drops and rings live only in the
## buffers' rows: these read them back for whoever asks, which the game's own pictures never do.
var drop_places: Array[Transform3D]:
	get:
		return _places(_drop_rows, _drop_count, DROP_ROWS)
var ring_places: Array[Transform3D]:
	get:
		return _places(_ring_rows, _ring_count, PLACE_ROWS)
var bush_places: Array[Transform3D] = []
## Each drop's color, in the order of the drops.
var drop_colors: Array[Color]:
	get:
		var out: Array[Color] = []
		for i in _drop_count:
			var held := _drop_rows[i * DROP_ROWS + PLACE_ROWS]
			out.append(Color(held.x, held.y, held.z, held.w))
		return out

var _whale := Node3D.new()
var _key: MeshInstance3D
var _drops: MultiMeshInstance3D
var _rings: MultiMeshInstance3D
var _time_s := 0.0
var _acts := Acts.new()
var _winner_color := Color.WHITE
## The two MultiMeshes' buffers, a row of four numbers at a time: three rows for each place, and for a drop a fourth
## for its color. Each is written whole, once a picture; the colors only when they change.
var _drop_rows := PackedVector4Array()
var _ring_rows := PackedVector4Array()
## The spout's drops come first in the buffer, the confetti's after them; then how many are shown.
var _water_count := FOAM.size() + JET_DROPS + LANDS_DEG.size() * ARC_DROPS
var _drop_count := 0
var _ring_count := LANDS_DEG.size() * RINGS_PER_LAND
## Where the arcs land, worked out again only when the spout's reach changes.
var _lands := PackedVector3Array()
var _reach := -1.0
## What does not change from picture to picture.
var _blowhole := Shapes.on_skin(BLOWHOLE)
var _key_lean := Basis(Vector3.BACK, KEY_LEAN_RAD)
## How far round the whale was last turned.
var _turned := INF


## Adds the fountain to the parent on the track that has one; returns it, or null on another track. With `built` off
## it stands empty until every step of build_steps() has run, in order; until then it must not be updated.
static func for_track(kit: Kit, track: RallyTrack, parent: Node, built := true) -> Node3D:
	if track.id != "loop_b":
		return null
	var out: Node3D = new(kit, track, built)
	parent.add_child(out)
	return out


func _init(kit: Kit, track: RallyTrack, built := true) -> void:
	name = "Fountain"
	position = Map.to_world(track, SPOT.x, SPOT.y)
	scale = Vector3.ONE * SIZE
	_whale.name = "Whale"
	_whale.transform = rest()
	if built:
		for step in build_steps(kit):
			step.call()


## How the whale lies in the fountain when it does nothing; the ending's whale lies the same.
static func rest() -> Transform3D:
	var turn := Basis(Vector3.UP, TURN_RAD)
	return Transform3D(turn, turn * ASIDE + Vector3.UP * Shapes.WHALE_HEIGHT)


## The whale's body. `m` holds it when its pieces ran just before; else it is kept, or made here at once.
static func kept_body(m := Models.Mesher.new()) -> ArrayMesh:
	return Kept.mesh(&"whale_body", func() -> ArrayMesh:
		if m.triangles() == 0:
			Shapes.body(m)
		return m.mesh(Kept.kit().material))


## What is left to build, in short pieces of work. A mesh that is kept is not made again.
func build_steps(kit: Kit) -> Array[Callable]:
	var out: Array[Callable] = [_add_pool.bind(kit), _add_bushes.bind(kit)]
	var body := Models.Mesher.new()
	if not Kept.has(&"whale_body"):
		out.append_array(Shapes.body_pieces(body))
	out.append_array([_add_body.bind(kit, body), _add_key.bind(kit), _build_water.bind(kit), _pose])
	return out


## Moves everything on by the time since the last picture, acting on what the race has come to. `looks` are its cars'.
func update(step_s: float, session: RaceSession, looks: Array[CarLook]) -> void:
	_time_s += step_s
	_acts.step(step_s, session)
	if not _acts.winner.is_empty():
		for look in looks:
			if look.id == _acts.winner and PlayerColors.of(look.color) != _winner_color:
				_winner_color = PlayerColors.of(look.color)
				_paint(_water_count, DROPS_MOST, _winner_color)
	_pose()


func _add_pool(kit: Kit) -> void:
	var mesh := Kept.mesh(&"whale_pool", func() -> ArrayMesh:
		var m := Models.Mesher.new()
		Shapes.pool(m)
		Shapes.collar(m, _whale.position)
		return m.mesh(Kept.kit().material))
	kit.instance(mesh, "Pool", false, self)


# The bushes, and then the whale's own node, which the body and the key go on.
func _add_bushes(kit: Kit) -> void:
	for turn in BUSH_TURNS:
		var at := Vector3(cos(turn * PI), 0, sin(turn * PI))
		at *= Vector3(Shapes.POOL.x + BUSH_PAST.x, 0, Shapes.POOL.y + BUSH_PAST.y)
		bush_places.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * BUSH_SIZE), at))
	kit.multi(Kept.mesh(&"bush", Town.bush_mesh.bind(Kept.kit())), "PoolBushes", bush_places, false, self)
	add_child(_whale)


func _add_body(kit: Kit, m: Models.Mesher) -> void:
	kit.instance(kept_body(m), "Body", false, _whale)


func _add_key(kit: Kit) -> void:
	var mesh := Kept.mesh(&"whale_key", func() -> ArrayMesh:
		var m := Models.Mesher.new()
		Shapes.key(m)
		return m.mesh(Kept.kit().material))
	_key = kit.instance(mesh, "Key", false, _whale)
	_key.position = Shapes.on_skin(KEY_SEAT) - Vector3(0, 0.2, 0)


static func _drop_mesh() -> ArrayMesh:
	var painted: StandardMaterial3D = Kept.kit().material.duplicate()
	painted.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var m := Models.Mesher.new()
	Shapes.drop(m)
	return m.mesh(painted)


static func _ring_mesh() -> ArrayMesh:
	var m := Models.Mesher.new()
	Shapes.ring(m)
	return m.mesh(Kept.kit().material)


func _build_water(kit: Kit) -> void:
	var room: Array[Transform3D] = []
	room.resize(DROPS_MOST)
	room.fill(Transform3D.IDENTITY)
	_drops = kit.multi(Kept.mesh(&"whale_drop", _drop_mesh), "Drops", room, false, self)
	# Colors can only be turned on while there are no instances.
	_drops.multimesh.instance_count = 0
	_drops.multimesh.use_colors = true
	_drops.multimesh.instance_count = DROPS_MOST
	room.resize(_ring_count)
	_rings = kit.multi(Kept.mesh(&"whale_ring", _ring_mesh), "Rings", room, false, self)
	_drop_rows.resize(DROPS_MOST * DROP_ROWS)
	_ring_rows.resize(_ring_count * PLACE_ROWS)
	_lands.resize(LANDS_DEG.size())
	_paint(0, _water_count, Shapes.DROP_MIDDLE)
	_paint(_water_count, DROPS_MOST, _winner_color)


# Colors the drops from place `from` up to, not with, place `to`.
func _paint(from: int, to: int, color: Color) -> void:
	for i in range(from, to):
		_drop_rows[i * DROP_ROWS + PLACE_ROWS] = Vector4(color.r, color.g, color.b, color.a)


func _pose() -> void:
	var turn := _acts.turn_rad()
	var height := Shapes.WHALE_HEIGHT + BOB_UNITS * sin(TAU * _time_s / BOB_S) + JUMP_UNITS[_acts.kind] * _acts.jump()
	if turn != _turned:
		_turned = turn
		_whale.basis = Basis(Vector3.UP, TURN_RAD + turn)
		# Turned round, the tail would reach over the curb in front: the whale draws back while it turns.
		var back := TURN_BACK_UNITS * (1.0 - cos(turn)) / 2.0
		_whale.position.z = (Basis(Vector3.UP, TURN_RAD) * ASIDE).z - back
	_whale.position.y = height
	var spin := Basis(Vector3.UP, 0.35 + TAU * _time_s / KEY_TURN_S)
	_key.basis = (_key_lean * spin).scaled_local(Vector3.ONE * KEY_SIZE)
	_pose_spout()
	_pose_rings()
	_write_water()


func _write_water() -> void:
	var drops := _drops.multimesh
	if drops.visible_instance_count != _drop_count:
		drops.visible_instance_count = _drop_count
	drops.buffer = _drop_rows.to_byte_array().to_float32_array()
	_rings.multimesh.buffer = _ring_rows.to_byte_array().to_float32_array()


# The places a buffer's rows hold, `stride` rows from one to the next.
static func _places(rows: PackedVector4Array, count: int, stride: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i in count:
		var x := rows[i * stride]
		var y := rows[i * stride + 1]
		var z := rows[i * stride + 2]
		var basis := Basis(Vector3(x.x, y.x, z.x), Vector3(x.y, y.y, z.y), Vector3(x.z, y.z, z.z))
		out.append(Transform3D(basis, Vector3(x.w, y.w, z.w)))
	return out


# A drop as wide as high and deep, at `at`, written as the drop number `k`.
func _put_round(k: int, wide: float, at: Vector3) -> void:
	var row := k * DROP_ROWS
	_drop_rows[row] = Vector4(wide, 0.0, 0.0, at.x)
	_drop_rows[row + 1] = Vector4(0.0, wide, 0.0, at.y)
	_drop_rows[row + 2] = Vector4(0.0, 0.0, wide, at.z)


func _pose_spout() -> void:
	var hole := _whale.transform * _blowhole
	var open := _acts.open()
	var head := hole + Vector3.UP * (SPOUT_UNITS + BIG_UNITS[_acts.kind] * open)
	var thick := 1.0 + BIG_WIDTH * open
	if BIG_REACH_UNITS * open != _reach:
		_set_lands(BIG_REACH_UNITS * open)
	for k in FOAM.size():
		var foam := FOAM[k]
		_put_round(k, foam.w * thick, head + Vector3(foam.x, foam.y, foam.z) * thick)
	_pose_jet(hole, head.y - hole.y, JET_WIDTH * thick)
	_pose_arcs(head, (ARC_LIFT_UNITS + BIG_LIFT_UNITS * open) * 4.0, ARC_WIDTH * thick)
	_drop_count = _water_count
	# Closed, the spout's confetti has no size: nothing of it is worked out.
	if _acts.kind == Acts.Kind.CELEBRATION and open > 0.0:
		_pose_confetti(head, open)
		_drop_count += WINNER_X.size() * WINNER_PER_COLUMN


func _set_lands(out: float) -> void:
	_reach = out
	for i in LANDS_DEG.size():
		var a := deg_to_rad(LANDS_DEG[i])
		_lands[i] = Vector3(cos(a) * (Shapes.POOL.x - 0.95 + out), Shapes.WATER_Y, sin(a) * (Shapes.POOL.y - 0.7 + out))


# The jet goes straight up from the hole, so its drops stand square to the board: no turning to work out.
func _pose_jet(from: Vector3, up: float, width: float) -> void:
	var moved := _time_s * DROPS_PER_S
	for i in JET_DROPS:
		var u := fposmod((i + moved) / JET_DROPS, 1.0)
		# Thin where it leaves, full on the way, every other one a little thinner.
		var wide := width * (0.8 if i % 2 == 1 else 1.0) * clampf(u * 6.0 + 0.45, 0.0, 1.0)
		var row := (FOAM.size() + i) * DROP_ROWS
		_drop_rows[row] = Vector4(wide, 0.0, 0.0, from.x)
		_drop_rows[row + 1] = Vector4(0.0, wide * DROP_LONG, 0.0, from.y + up * u)
		_drop_rows[row + 2] = Vector4(0.0, 0.0, wide, from.z)


# The arcs thrown from the head to where they land. A drop's own length lies along its way, and its width square to
# the way and to the sofa's side of it. Every arc goes well to one side, so that side is never lost. What the drops at
# one step of all the arcs share is worked out once.
func _pose_arcs(head: Vector3, rise: float, width: float) -> void:
	var moved := _time_s * DROPS_PER_S
	var fall := Shapes.WATER_Y - head.y
	var first := (FOAM.size() + JET_DROPS) * DROP_ROWS
	for i in ARC_DROPS:
		var u := fposmod((i + moved) / ARC_DROPS, 1.0)
		var y := head.y + fall * u + rise * u * (1.0 - u)
		var vy := fall + rise * (1.0 - 2.0 * u)
		var wide := width * (0.8 if i % 2 == 1 else 1.0) * clampf(u * 6.0 + 0.45, 0.0, 1.0)
		var row := first + i * DROP_ROWS
		for land in _lands:
			var vx := land.x - head.x
			var vz := land.z - head.z
			var flat := vx * vx + vy * vy
			var side := wide / sqrt(flat)
			var whole := sqrt(flat + vz * vz)
			var along := wide * DROP_LONG / whole
			var third := side / whole
			_drop_rows[row] = Vector4(vy * side, vx * along, -vx * vz * third, head.x + vx * u)
			_drop_rows[row + 1] = Vector4(-vx * side, vy * along, -vy * vz * third, y)
			_drop_rows[row + 2] = Vector4(0.0, vz * along, flat * third, head.z + vz * u)
			row += ARC_DROPS * DROP_ROWS


# The winner's confetti, after the spout's drops; it grows and shrinks with the spout. Its color is painted already.
func _pose_confetti(head: Vector3, open: float) -> void:
	var end := Shapes.WATER_Y + WINNER_END_UNITS
	var k := _water_count
	for column in WINNER_X.size():
		for j in WINNER_PER_COLUMN:
			var start := (j + WINNER_START[column]) / WINNER_PER_COLUMN
			var fallen := fposmod(start + _time_s * WINNER_FALLS_PER_S, 1.0)
			var forward := head.z + WINNER_Z[column] + WINNER_FORWARD_UNITS * fallen
			# Small where it appears and where it goes, so that none pops.
			var shown := clampf(minf(fallen, 1.0 - fallen) * 8.0, 0.0, 1.0) * open
			_put_round(k, WINNER_SIZES[(column + j * 2) % WINNER_SIZES.size()] * shown,
				Vector3(head.x + WINNER_X[column], lerpf(head.y, end, fallen), forward))
			k += 1


func _pose_rings() -> void:
	for i in _ring_count:
		var land := _lands[i / RINGS_PER_LAND]
		var u := fposmod(_time_s * RINGS_PER_S + float(i % RINGS_PER_LAND) / RINGS_PER_LAND, 1.0)
		var size := RING_UNITS * (0.25 + u * 0.9)
		var row := i * PLACE_ROWS
		_ring_rows[row] = Vector4(size, 0.0, 0.0, land.x)
		_ring_rows[row + 1] = Vector4(0.0, (1.0 - u) * 1.6 + 0.05, 0.0, RING_Y)
		_ring_rows[row + 2] = Vector4(0.0, 0.0, size, land.z)
