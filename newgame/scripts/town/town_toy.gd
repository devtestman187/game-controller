## A player's toy as it stands in the town: their animal, hat and face, as Rally's driver wears them, on a small body
## with feet. The arms are nodes of their own, "ArmLeft" (+X, as the toy faces +Z) and "ArmRight", each from its
## shoulder along its +Y, so that they can be moved. A toy with raised arms has the cheering face. A mesh is shared by
## all toys of its look for as long as it is kept.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const TownMesh := preload("res://scripts/town/town_mesh.gd")
const Step := preload("res://scripts/town/town_step.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const KeptFew := preload("res://scripts/kept_few.gd")

## The head's code (doll_head.gd), loaded by name when first used: the title brings this script, and must not wait for
## the animals' heads (title_ahead.gd reads them on a thread).
const HEAD_CODE := "res://scripts/toys/doll_head.gd"
## On a holder of a toy: what the standing toy was made for.
const TOY_FOR := "toy_for"
## The driver's neck sits this high over the ground.
const NECK_HIGH := 0.85
const SHOULDER := Vector3(0.5, 1.25, 0.05)
## The arms' nodes, by side as in HANDS_DOWN.
const ARMS: Array[String] = ["ArmRight", "ArmLeft"]
## Where the hands are, the one on -X first: hanging, and thrown up, past the ears and hats. Each pose's two are
## mirror images, so that the arms are one length and level (a child reads unlike arms as something wrong).
const HANDS_DOWN: Array[Vector3] = [Vector3(-1.02, 0.72, 0.3), Vector3(1.02, 0.72, 0.3)]
const HANDS_UP: Array[Vector3] = [Vector3(-1.65, 2.85, 0.15), Vector3(1.65, 2.85, 0.15)]
## An arm's radius at the shoulder and at the hand, and the hand's: thrown up they are bigger, to read from far.
const ARM_DOWN := Vector3(0.2, 0.17, 0.27)
const ARM_UP := Vector3(0.24, 0.21, 0.4)
const ARM_SHADE := 0.25
## On the body of a toy made for a crown, where its hat or halo is worn another way there: its two bodies.
const UNDER_CROWN := &"body_under_crown"
const BARE := &"body_bare"
## On a toy made for a crown.
const FOR_CROWN := &"for_crown"
## On a toy: where its animal's head wants the crown, against the usual place.
const CROWN_PLACE := &"crown_place"
## An angel's halo is at most this high over the head's middle, in head radii, so that the toy stays in the room the
## trophy houses' cameras leave over a roof (house_layout.TOY_HIGH): over a party hat it rings the pompom. Under the
## crown it is just this high, level with the crown's tips and inside them (town_crown.gd).
const HALO := Vector2(0, 1.9)
const CROWN_HALO := Vector2(1.9, 1.9)

## Eight players' toys in both poses, here and away, bare and crowned, are 9.5 MB (1.2 MB a look).
const MOST_BYTES := 10000000

static var _built := KeptFew.new(MOST_BYTES)
## Bodies begun by their trunk's step and not yet finished: one is used up by the body's own step, so this holds no
## more than a thrown-out list left (a few kB each).
static var _trunks: Dictionary[String, Trunk] = {}
## A body as far as its feet and torso; `from` is the corner where what is raised to the neck begins.
class Trunk:
	var mesher := Inked.new()
	var from := 0
	## Of DRESS_STEPS; `head_from` is the corner where the head begins.
	var done := 0
	var head_from := 0


## For fine_steps(): the head's parts in this many runs, and the body's dressing in this many steps.
const HEAD_RUNS := 4
const DRESS_STEPS := 3

## One paint for every toy, the first one's: a mesh is shared while it is kept (kept_few.gd drops the longest unused),
## so each would else carry the paint of whoever made it first, and a screen's draws would depend on who had cheered
## where.
static var _paint: Material


func _init(kit: Kit) -> void:
	if _paint == null:
		_paint = kit.material


## Drops the kept toys, so that a test sees what gets built from then on.
static func forget() -> void:
	_built.clear()
	_trunks.clear()


## The toy's meshes ahead of make(), in pieces: the head, the trunk, the body, the arms. None for what is made.
func ready_steps(look: PlayerLook, arms_up: bool, away: bool, crowned := false) -> Array[Step]:
	var two := crowned and _changes_under_crown(look)
	if _built.has(_body_key(look, arms_up, away)) \
			and (not two or _built.has(_body_key(_under_crown(look), arms_up, away, CROWN_HALO))):
		return []
	var out: Array[Step] = [Step.new("toy head", _head_ahead.bind(look, HALO)),
		Step.new("toy trunk", _trunk_ahead.bind(look, arms_up, away, HALO)),
		Step.new("toy body", _body_mesh.bind(look, arms_up, away))]
	if two:
		var under := _under_crown(look)
		out.append(Step.new("toy head", _head_ahead.bind(under, CROWN_HALO)))
		out.append(Step.new("toy trunk", _trunk_ahead.bind(under, arms_up, away, CROWN_HALO)))
		out.append(Step.new("toy body", _body_mesh.bind(under, arms_up, away, CROWN_HALO)))
	out.append_array([Step.new("toy arm", _arm_mesh.bind(look, 0, arms_up, away)),
		Step.new("toy arm", _arm_mesh.bind(look, 1, arms_up, away))])
	return out


## ready_steps() cut finer, for who must fit them into a running race: the head in its own pieces, and the body's
## face apart from its mesh. The head's code has to be loaded first.
func fine_steps(look: PlayerLook, arms_up: bool, away: bool) -> Array[Callable]:
	var out: Array[Callable] = []
	if _built.has(_body_key(look, arms_up, away)):
		return out
	out.assign(_head_code().call("head_pieces", look, HALO, HEAD_RUNS))
	out.append(_trunk_ahead.bind(look, arms_up, away, HALO))
	for i in DRESS_STEPS:
		out.append(_dress_ahead.bind(look, arms_up, away, HALO))
	out.append(_body_mesh.bind(look, arms_up, away))
	out.append(_arm_mesh.bind(look, 0, arms_up, away))
	out.append(_arm_mesh.bind(look, 1, arms_up, away))
	return out


## ready_steps() for a toy of the town: a laughing one gets the calm toy made too, which it wears in the moment after
## a game until its arms go up.
func town_steps(look: PlayerLook, arms_up: bool, away: bool) -> Array[Step]:
	var out := ready_steps(look, arms_up, away)
	if arms_up:
		out.append_array(ready_steps(look, false, away))
	return out


## The smiling body of this look at rest, if it has been made; null else. It builds nothing.
static func calm_body(look: PlayerLook, away: bool) -> Mesh:
	return _built.take(_body_key(look, false, away))


## The same body, made now if it has not been.
func calm_body_now(look: PlayerLook) -> Mesh:
	return _body_mesh(look, false, false)


## The holder's toy for this lot; made anew only when its look or pose has changed, or whether it is for a crown.
func stand_on(holder: Node3D, lot: ViewLot, crowned := false) -> Node3D:
	var toy_for := [lot.look.paint_key(), lot.look.hat, lot.here, lot.cheers, crowned]
	var toy := holder.get_node_or_null("Toy") as Node3D
	if toy == null or holder.get_meta(TOY_FOR) != toy_for:
		if toy != null:
			holder.remove_child(toy)
			toy.free()
		toy = make(lot.look, lot.cheers, not lot.here, crowned)
		holder.add_child(toy)
		holder.set_meta(TOY_FOR, toy_for)
	return toy


## What the toys are drawn with, for a part put on one.
func material() -> Material:
	return _paint


## The toy with its feet at the node's origin, facing +Z. One that gets a crown (town_crown.gd) is made `crowned`: it
## then has a second body, for its hat as it goes under one.
func make(look: PlayerLook, arms_up := false, away := false, crowned := false) -> Node3D:
	var out := Node3D.new()
	out.name = "Toy"
	for part: String in ["Body", ARMS[0], ARMS[1]]:
		TownMesh.node(out, part, null)
	var place: Transform3D = _head_code().call("crown_place", look.animal)
	out.set_meta(CROWN_PLACE, place)
	out.set_meta(FOR_CROWN, crowned)
	_dress_toy(out, look, arms_up, away)
	return out


## Changes a made toy's meshes to this look and pose, keeping its nodes and the crown on it.
func pose(toy: Node3D, look: PlayerLook, arms_up: bool, away: bool) -> void:
	_dress_toy(toy, look, arms_up, away)
	var crown := toy.get_node_or_null("Crown") as Node3D
	if crown != null:
		wear_crown(toy, crown.visible)


## Which of its two bodies a toy made for a crown has on: the one for under a crown that is seen, or the bare one.
static func wear_crown(toy: Node3D, seen: bool) -> void:
	var body := toy.get_node_or_null("Body") as MeshInstance3D
	if body != null and body.has_meta(UNDER_CROWN):
		body.mesh = body.get_meta(UNDER_CROWN if seen else BARE)


## A toy's arm: side 0 is its right one (-X), 1 its left.
static func arm(toy: Node3D, side: int) -> MeshInstance3D:
	return toy.get_node(ARMS[side]) as MeshInstance3D


func _dress_toy(toy: Node3D, look: PlayerLook, arms_up: bool, away: bool) -> void:
	var body := toy.get_node("Body") as MeshInstance3D
	body.mesh = _body_mesh(look, arms_up, away)
	# A meta set to null is taken off.
	var two: bool = toy.get_meta(FOR_CROWN, false) and _changes_under_crown(look)
	body.set_meta(BARE, body.mesh if two else null)
	body.set_meta(UNDER_CROWN, _body_mesh(_under_crown(look), arms_up, away, CROWN_HALO) if two else null)
	for side in 2:
		var on := arm(toy, side)
		on.mesh = _arm_mesh(look, side, arms_up, away)
		on.transform = Transform3D(Basis(Quaternion(Vector3.UP, _way(side, arms_up).normalized())), _from(side, arms_up))


static func _head_code() -> GDScript:
	return load(HEAD_CODE) as GDScript


func _head_ahead(look: PlayerLook, halo: Vector2) -> void:
	_head_code().call("head", look, halo)


static func _under_crown(look: PlayerLook) -> PlayerLook:
	var out := look.copy()
	out.hat = CarParts.under_crown(look.hat)
	return out


static func _changes_under_crown(look: PlayerLook) -> bool:
	return CarParts.under_crown(look.hat) != look.hat or look.face == "angel"


static func _from(side: int, arms_up: bool) -> Vector3:
	var hand := HANDS_UP[side] if arms_up else HANDS_DOWN[side]
	return SHOULDER * Vector3(signf(hand.x), 1, 1)


static func _way(side: int, arms_up: bool) -> Vector3:
	return (HANDS_UP[side] if arms_up else HANDS_DOWN[side]) - _from(side, arms_up)


## Where an arm of a toy made with `built_up` stands when `raised` of the way up (0 hanging, 1 up): the arm turns and
## is stretched to reach as far as that pose does.
static func arm_at(side: int, raised: float, built_up: bool) -> Transform3D:
	var down := _way(side, false)
	var up := _way(side, true)
	var way := down.normalized().slerp(up.normalized(), raised)
	var long := lerpf(down.length(), up.length(), raised) / _way(side, built_up).length()
	return Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3(1, long, 1)),
		_from(side, built_up))


static func _body_key(look: PlayerLook, arms_up: bool, away: bool, halo := HALO) -> String:
	return "body %s %s %s %s %s" % [look.paint_key(), look.hat, arms_up, away, halo]


func _body_mesh(look: PlayerLook, arms_up: bool, away: bool, halo := HALO) -> ArrayMesh:
	var key := _body_key(look, arms_up, away, halo)
	return _kept(key, away, _body.bind(look, arms_up, halo, key))


func _trunk_ahead(look: PlayerLook, arms_up: bool, away: bool, halo: Vector2) -> void:
	var key := _body_key(look, arms_up, away, halo)
	if not _built.has(key):
		_trunks[key] = _trunk(look.ink())


func _arm_mesh(look: PlayerLook, side: int, arms_up: bool, away: bool) -> ArrayMesh:
	return _kept("arm %s %s %s %s" % [look.paint_key(), side, arms_up, away], away,
		_arm.bind(look, _way(side, arms_up).length(), ARM_UP if arms_up else ARM_DOWN))


func _kept(key: String, away: bool, build: Callable) -> ArrayMesh:
	if not _built.has(key):
		var mesh: ArrayMesh = build.call()
		var made := TownMesh.gray(mesh, _paint) if away else mesh
		_built.put(key, made, KeptFew.mesh_bytes(made))
	return _built.take(key)


func _trunk(color: Color) -> Trunk:
	var out := Trunk.new()
	var m := out.mesher
	m.cylinder(Vector3(0, 0.62, 0), Vector3(0.78, 0.6, 0.95), color, 12)
	m.cylinder(Vector3(0, 0.2, 0), Vector3(0.7, 0.78, 0.14), color.darkened(0.18), 12)
	for x: float in [-0.36, 0.36]:
		m.ball(Vector3(x, 0.17, 0.62), Vector3(0.34, 0.22, 0.42), color.darkened(0.42), Vector2i(8, 4))
	out.from = m.corners()
	SpeedCars.add_torso(m, color)
	return out


func _body(look: PlayerLook, wins: bool, halo: Vector2, key: String) -> ArrayMesh:
	var trunk: Trunk = _trunks.get(key)
	_trunks.erase(key)
	if trunk == null:
		trunk = _trunk(look.ink())
	while trunk.done < DRESS_STEPS:
		_dress(trunk, look, wins, halo)
	return trunk.mesher.mesh(_paint)


func _dress_ahead(look: PlayerLook, arms_up: bool, away: bool, halo: Vector2) -> void:
	var trunk: Trunk = _trunks.get(_body_key(look, arms_up, away, halo))
	if trunk != null and trunk.done < DRESS_STEPS:
		_dress(trunk, look, arms_up, halo)


# The next of the dressing's steps: the head goes on the trunk, then its face, then both go up to the neck.
func _dress(trunk: Trunk, look: PlayerLook, wins: bool, halo: Vector2) -> void:
	var m := trunk.mesher
	match trunk.done:
		0:
			trunk.head_from = _head_code().call("add_to_toy", m, look, halo)
		1:
			_head_code().call("face_toy", m, look, wins)
		_:
			m.move(trunk.head_from, Transform3D(Basis.IDENTITY, SpeedCars.HEAD_AT))
			m.move(trunk.from, Transform3D(Basis.IDENTITY, Vector3(0, NECK_HIGH, 0)))
	trunk.done += 1


func _arm(look: PlayerLook, length: float, radii: Vector3) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.cylinder(Vector3(0, length * 0.5, 0), Vector3(radii.x, radii.y, length), look.ink().darkened(ARM_SHADE), 7)
	m.ball(Vector3(0, length, 0), Vector3.ONE * radii.z, Kit.WHITE, Vector2i(8, 5))
	return m.mesh(_paint)
