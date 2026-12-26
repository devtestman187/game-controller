## A player's toy as it stands in the town: Rally's head and hat on a small body with feet. The arms are nodes of their
## own, "ArmLeft" (+X, as the toy faces +Z) and "ArmRight", each from its shoulder along its +Y, so that they can be
## moved. Every mesh is made once for its look and shared.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const TownMesh := preload("res://scripts/town/town_mesh.gd")
const Step := preload("res://scripts/town/town_step.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

## On a holder of a toy: what the standing toy was made for.
const TOY_FOR := "toy_for"
## The driver's neck sits this high over the ground.
const NECK_HIGH := 0.85
const SHOULDER := Vector3(0.5, 1.25, 0.05)
## Where the hands are, the one on -X first: hanging, and thrown up with the left one higher, past the hat.
const HANDS_DOWN: Array[Vector3] = [Vector3(-1.02, 0.72, 0.3), Vector3(1.02, 0.72, 0.3)]
const HANDS_UP: Array[Vector3] = [Vector3(-1.65, 2.85, 0.15), Vector3(1.8, 3.4, 0.15)]
## An arm's radius at the shoulder and at the hand, and the hand's: thrown up they are bigger, to read from far.
const ARM_DOWN := Vector3(0.2, 0.17, 0.27)
const ARM_UP := Vector3(0.24, 0.21, 0.4)
const ARM_SHADE := 0.25
## On a toy's body: the body it has under the crown, where its hat is worn another way there.
const UNDER_CROWN := &"body_under_crown"

static var _built: Dictionary[String, ArrayMesh] = {}
## One paint for every toy, the first one's: the meshes are kept for good, so each would else carry the paint of
## whoever made it first, and a screen's draws would depend on who had cheered where.
static var _paint: Material

var _cars: SpeedCars


func _init(kit: Kit) -> void:
	if _paint == null:
		_paint = kit.material
	_cars = SpeedCars.new(kit)


## The toy's meshes ahead of make(), in pieces: the head, the body, the arms. None for what is made.
func ready_steps(look: PlayerLook, arms_up: bool, away: bool) -> Array[Step]:
	if _built.has(_body_key(look, arms_up, away)):
		return []
	var out: Array[Step] = []
	for worn: PlayerLook in [look, _under_crown(look)]:
		if out.is_empty() or worn.hat != look.drawn_hat():
			out.append(Step.new("toy head", _head.bind(worn, arms_up)))
			out.append(Step.new("toy body", _body_mesh.bind(worn, arms_up, away)))
	out.append_array([Step.new("toy arm", _arm_mesh.bind(look, 0, arms_up, away)),
		Step.new("toy arm", _arm_mesh.bind(look, 1, arms_up, away))])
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
	return _built.get(_body_key(look, false, away))


## The holder's toy for this lot; made anew only when its look or pose has changed.
func stand_on(holder: Node3D, lot: ViewLot) -> Node3D:
	var toy_for := [lot.look.paint_key(), lot.look.hat, lot.here, lot.cheers]
	var toy := holder.get_node_or_null("Toy") as Node3D
	if toy == null or holder.get_meta(TOY_FOR) != toy_for:
		if toy != null:
			holder.remove_child(toy)
			toy.free()
		toy = make(lot.look, lot.cheers, not lot.here)
		holder.add_child(toy)
		holder.set_meta(TOY_FOR, toy_for)
	return toy


## What the toys are drawn with, for a part put on one.
func material() -> Material:
	return _paint


## The toy with its feet at the node's origin, facing +Z.
func make(look: PlayerLook, arms_up := false, away := false) -> Node3D:
	var out := Node3D.new()
	out.name = "Toy"
	var body := TownMesh.node(out, "Body", _body_mesh(look, arms_up, away))
	var under := _under_crown(look)
	if under.hat != look.drawn_hat():
		body.set_meta(UNDER_CROWN, _body_mesh(under, arms_up, away))
	for side in 2:
		var way := _way(side, arms_up)
		var arm := TownMesh.node(out, "ArmRight" if side == 0 else "ArmLeft", _arm_mesh(look, side, arms_up, away))
		arm.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())), _from(side, arms_up))
	return out


## Changes a made toy's meshes to this look and pose, keeping its nodes.
func pose(toy: Node3D, look: PlayerLook, arms_up: bool, away: bool) -> void:
	(toy.get_node("Body") as MeshInstance3D).mesh = _body_mesh(look, arms_up, away)
	for side in 2:
		var arm := toy.get_node("ArmRight" if side == 0 else "ArmLeft") as MeshInstance3D
		arm.mesh = _arm_mesh(look, side, arms_up, away)
		arm.transform = Transform3D(Basis(Quaternion(Vector3.UP, _way(side, arms_up).normalized())), _from(side, arms_up))


static func _under_crown(look: PlayerLook) -> PlayerLook:
	var out := look.copy()
	out.hat = CarParts.under_crown(look.drawn_hat())
	return out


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


static func _body_key(look: PlayerLook, arms_up: bool, away: bool) -> String:
	return "body %s %s %s %s" % [look.paint_key(), look.hat, arms_up, away]


func _body_mesh(look: PlayerLook, arms_up: bool, away: bool) -> ArrayMesh:
	return _kept(_body_key(look, arms_up, away), away, _body.bind(look, arms_up))


func _arm_mesh(look: PlayerLook, side: int, arms_up: bool, away: bool) -> ArrayMesh:
	return _kept("arm %s %s %s %s" % [look.paint_key(), side, arms_up, away], away,
		_arm.bind(look, _way(side, arms_up).length(), ARM_UP if arms_up else ARM_DOWN))


func _head(look: PlayerLook, wins: bool) -> ArrayMesh:
	var key := "head %s %s %s" % [look.paint_key(), look.hat, wins]
	if not _built.has(key):
		_built[key] = _laughing(look) if wins else _cars.driver_mesh(look.ink(), CarParts.worn(look.drawn_hat()))
	return _built[key]


func _kept(key: String, away: bool, build: Callable) -> ArrayMesh:
	if not _built.has(key):
		var mesh: ArrayMesh = build.call()
		_built[key] = TownMesh.gray(mesh, _paint) if away else mesh
	return _built[key]


func _body(look: PlayerLook, wins: bool) -> ArrayMesh:
	var color := look.ink()
	var body := Models.Mesher.new()
	body.cylinder(Vector3(0, 0.62, 0), Vector3(0.78, 0.6, 0.95), color, 12)
	body.cylinder(Vector3(0, 0.2, 0), Vector3(0.7, 0.78, 0.14), color.darkened(0.18), 12)
	for x: float in [-0.36, 0.36]:
		body.ball(Vector3(x, 0.17, 0.62), Vector3(0.34, 0.22, 0.42), color.darkened(0.42), Vector2i(8, 4))
	var head := _head(look, wins)
	return TownMesh.joined([body.mesh(_paint), head],
		[Transform3D.IDENTITY, Transform3D(Basis.IDENTITY, Vector3(0, NECK_HIGH, 0))], _paint)


# The winner's head: the race driver's with eyes shut in laughing and an open mouth.
func _laughing(look: PlayerLook) -> ArrayMesh:
	var color := look.ink()
	var m := Models.Mesher.new()
	SpeedCars.add_torso(m, color)
	SpeedCars.add_skull(m, color)
	for x: float in [-SpeedCars.EYE_X, SpeedCars.EYE_X]:
		var eye := SpeedCars.HEAD_AT + Vector3(x, 0.08, 0.95)
		for half: float in [-1.0, 1.0]:
			m.box(eye + Vector3(half * 0.09, 0, 0), Vector3(0.24, 0.07, 0.07), Kit.INK,
				Basis(Vector3.BACK, -half * 0.7))
		SpeedCars.add_cheek(m, x)
	var mouth := SpeedCars.HEAD_AT + SpeedCars.MOUTH_AT
	m.ball(mouth, Vector3(0.23, 0.17, 0.1), Kit.INK, Vector2i(10, 5))
	m.ball(mouth + Vector3(0, -0.07, 0.06), Vector3(0.13, 0.08, 0.07), SpeedCars.CHEEK, Vector2i(8, 4))
	SpeedCars.add_hat(m, color, CarParts.worn(look.drawn_hat()))
	return m.mesh(_paint)


func _arm(look: PlayerLook, length: float, radii: Vector3) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.cylinder(Vector3(0, length * 0.5, 0), Vector3(radii.x, radii.y, length), look.ink().darkened(ARM_SHADE), 7)
	m.ball(Vector3(0, length, 0), Vector3.ONE * radii.z, Kit.WHITE, Vector2i(8, 5))
	return m.mesh(_paint)
