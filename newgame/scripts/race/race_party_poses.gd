## What the drivers show, on the big screen and in the lone phone's race: each picture the race's reaction, worn by
## swapping the driver's mesh. The meshes and all their furthest points are worked out before the race, so a running
## picture only looks them up.
extends RefCounted

const Frame := preload("res://scripts/race/race_party_frame.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const Motion := preload("res://scripts/race/race_driver_motion.gd")
const Reaction := preload("res://scripts/race/race_reaction.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const HitLook := preload("res://scripts/race/race_hit_look.gd")

## Every pose as (kind, side): a turn has two.
const POSES: Array[Vector2i] = [Vector2i(DriverState.Kind.PLAIN, 0), Vector2i(DriverState.Kind.TURN, -1),
	Vector2i(DriverState.Kind.TURN, 1), Vector2i(DriverState.Kind.GAIN, 0), Vector2i(DriverState.Kind.BUMP, 0),
	Vector2i(DriverState.Kind.BUMPED, 0), Vector2i(DriverState.Kind.WIN, 0)]

## Times a car's outlines were worked out.
static var builds := 0

var _meshes: DriverMesh
var _reaction: Reaction
## The hit cars' lean and press: one per race, so a new race starts with none.
var _hits: HitLook
var _nodes: Dictionary[String, MeshInstance3D]
var _motions: Dictionary[Node3D, Motion] = {}
## By car id, in the mesh's units: the furthest points of the driver without arms, turned as far as a head turns, and
## how far the furthest point of all poses is.
var _head: Dictionary[String, PackedVector3Array] = {}
var _longest: Dictionary[String, float] = {}
## What is worked out of a driver's mesh stays on the mesh, so that it goes when the mesh does: on each pose's mesh
## [generation, furthest points, how far the furthest is], on a look's plain mesh [generation, what _head holds, what
## _longest holds].
const OUTLINE := &"race_outline"
const HEAD := &"race_head"

## Raised by forget(): what is from before it counts as not worked out.
static var _generation := 0
## Meshes outlined since forget().
static var _outlined := 0
## The furthest points of the mesh each driver wears.
var _shown: Dictionary[String, PackedVector3Array] = {}
## By car id, the pose each wears, as kind and side in one number.
var _worn: Dictionary[String, int] = {}


## `nodes` are the drivers by car id; each is dressed plain at once.
func _init(meshes: DriverMesh, session: RaceSession, nodes: Dictionary[String, MeshInstance3D]) -> void:
	_meshes = meshes
	_nodes = nodes
	for id in nodes:
		_outline(id)
	restart(session)


## Another race for the same drivers: all plain and at rest again, with nothing built.
func restart(session: RaceSession) -> void:
	_reaction = Reaction.new(session.sim)
	_hits = HitLook.new()
	for id in _nodes:
		_motions[_nodes[id]] = Motion.new()
	_worn.clear()
	dress()


## One picture, `step_s` after the last one. It takes the session's events, so only one of these may serve a session.
func update(step_s: float, session: RaceSession) -> void:
	var events := session.take_events()
	_reaction.update(step_s, events, session.places())
	_hits.update(session.sim, events, session.blend.time_s(session.sim, session.draw_share()))
	dress()
	move(step_s)


## Moves each driver's tip and dip on toward where their reaction has them `step_s` later.
func move(step_s: float) -> void:
	for id in _nodes:
		_motions[_nodes[id]].follow(_reaction.of(id), step_s)


## How `driver` is tipped and dipped just now.
func motion_on(driver: Node3D) -> Motion:
	return _motions[driver]


## Puts each driver into the pose their reaction names.
func dress() -> void:
	for id in _nodes:
		var state := _reaction.of(id)
		# A side is -1, 0 or 1.
		var pose := state.kind * 3 + state.side
		if _worn.get(id, -2) == pose:
			continue
		_worn[id] = pose
		var mesh := mesh_of(id, state.kind, state.side)
		_nodes[id].mesh = mesh
		_shown[id] = _kept_on(mesh, OUTLINE)[1]


func hits() -> HitLook:
	return _hits


func of(id: String) -> DriverState:
	return _reaction.of(id)


func mesh_of(id: String, kind: DriverState.Kind, side: int) -> ArrayMesh:
	return _meshes.mesh_of(id, kind, side)


func longest(id: String) -> float:
	return _longest[id]


## The head, hat and body of every pose, without the arms.
func head_outline(id: String) -> PackedVector3Array:
	return _head[id]


func shown_outline(id: String) -> PackedVector3Array:
	return _shown[id]


## Drops the kept outlines, so that a test sees what gets worked out from then on.
static func forget() -> void:
	_generation += 1
	_outlined = 0
	builds = 0


static func kept() -> int:
	return _outlined


## Whether the outlines of a look with these meshes, one a slot with the plain one first, are all worked out.
static func worked_out(posed: Array[ArrayMesh]) -> bool:
	var all := not _kept_on(posed[DriverState.Kind.PLAIN], HEAD).is_empty()
	for mesh in posed:
		all = all and not _kept_on(mesh, OUTLINE).is_empty()
	return all


static func _kept_on(mesh: ArrayMesh, what: StringName) -> Array:
	var none: Array = []
	var on: Array = mesh.get_meta(what, none)
	return on if not on.is_empty() and on[0] == _generation else none


## One of POSES ahead of `keep`, which then has less to do in its picture; returns the mesh it is kept by.
static func keep_pose(meshes: DriverMesh, id: String, pose: Vector2i) -> ArrayMesh:
	var mesh := meshes.mesh_of(id, pose.x as DriverState.Kind, pose.y)
	keep_mesh(mesh)
	return mesh


## The furthest points of one pose's mesh, unless it holds them already.
static func keep_mesh(mesh: ArrayMesh) -> void:
	if not _kept_on(mesh, OUTLINE).is_empty():
		return
	var points := Frame.unique(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	var far := 0.0
	for p in points:
		far = maxf(far, p.length())
	mesh.set_meta(OUTLINE, [_generation, Frame.furthest(points), far])
	_outlined += 1


## Works out what of car `id`'s outlines is not kept already; returns the plain mesh the look's are kept by. Every
## pose is looked at: the store drops mesh by mesh, and one built anew has no outline, though the plain one may.
static func keep(meshes: DriverMesh, id: String) -> ArrayMesh:
	var plain := meshes.mesh_of(id, DriverState.Kind.PLAIN, 0)
	var far := 0.0
	for pose in POSES:
		var posed: float = _kept_on(keep_pose(meshes, id, pose), OUTLINE)[2]
		far = maxf(far, posed)
	if not _kept_on(plain, HEAD).is_empty():
		return plain
	builds += 1
	# The plain driver is the body without arms; a turn brings the head and its hat round by as much as this.
	var body: PackedVector3Array = _kept_on(plain, OUTLINE)[1]
	var turned := body.duplicate()
	for side: float in [-1.0, 1.0]:
		turned.append_array(Transform3D(Basis(Vector3.UP, side * deg_to_rad(DriverMesh.TURN_YAW_DEG))) * body)
	plain.set_meta(HEAD, [_generation, Frame.furthest(turned), far])
	return plain


func _outline(id: String) -> void:
	var on := _kept_on(keep(_meshes, id), HEAD)
	_head[id] = on[1]
	_longest[id] = on[2]
