## The Rally's ending at the whale: the whale takes a breath, its one stream lifts the raft with the numbered steps, the
## players' toys cheer on it and a fourth claps on a lily pad. A child of the track's fountain, so its units are the
## fountain's. It is built one step a picture ahead of the moment; pose() follows the one time it is given.
extends Node3D

const Kit := preload("res://scripts/speed_kit.gd")
const Models := preload("res://scripts/models.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const Whale := preload("res://scripts/race/race_whale.gd")
const Shapes := preload("res://scripts/race/race_whale_mesh.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const TownToy := preload("res://scripts/town/town_toy.gd")
const Table := preload("res://scripts/vehicles/vehicle_table.gd")
const Vehicles := preload("res://scripts/vehicles/vehicle_meshes.gd")
const Cast := preload("res://scripts/race/race_podium_cast.gd")
const Water := preload("res://scripts/race/race_podium_water.gd")
const Look := preload("res://scripts/race/race_podium_look.gd")

const TOY_SIZE := 0.8
const VEHICLE_SIZE := 0.65
## The clear piece of stream between the whale and the raft, about a third of the whale's height over the water.
const STREAM_GAP := 2.25
## How far the raft's deck is under its top: at rest it sits just over the blowhole.
const DECK := 0.32
const PULSE_UNITS := 0.16
const PULSE_S := 2.2
const TILT_RAD := 0.025
const BREATH_S := 0.8
const BREATH_SHARE := 0.08
## When the stream pushes up and when it lets down again, as (from, how long).
const UP := Vector2(0.6, 0.9)
const DOWN := Vector2(5.0, 0.85)
const PAD_AT := Vector3(4.5, Shapes.WATER_Y, 2.5)
## The vehicles beside the pool, for first, second, third and fourth: place and turn.
const PARKED: Array[Vector3] = [Vector3(-7.0, 0, 2.7), Vector3(-9.0, 0, 1.4), Vector3(7.6, 0, 2.7),
	Vector3(9.4, 0, 0.8)]
const PARKED_TURN: Array[float] = [2.6, 2.3, -2.6, -2.3]

## What the raft, toys, pad and vehicles wear, and the whale's own, a little more in the evening; see light().
var paint := Look.show_paint(1.0)
var whale_paint := Look.show_paint(Look.WHALE_STRENGTH)
var whale := Node3D.new()
## The raft with its steps, numbers and the top toys.
var raft := Node3D.new()
var pad := Node3D.new()
var water := Water.new()
## The toy of each place, first place first; set by arrange().
var toys: Array[Node3D] = []
## Each toy's right and left arm, in the toys' order.
var _arms: Array[Node3D] = []

var _kit := Kit.new()
## Kept, as the steps it hands out are its own methods.
var _maker := TownToy.new(_kit)
var _todo: Array[Callable] = []
var _holders: Dictionary[String, Node3D] = {}
var _vehicles: Dictionary[String, Node3D] = {}
var _steps := 3
var _blowhole := Vector3.ZERO


## `looks` are all cars of the race, `steps` how many steps the podium gets (2 or 3).
func _init(looks: Array[CarLook], steps: int) -> void:
	name = "Podium"
	_steps = steps
	# The raft, its figures and the pad are one each: a figure's letters are costly to draw up.
	_todo = [_add_whale, _add_raft]
	for i in Cast.spots(steps).size():
		_todo.append(_add_number.bind(i))
	# The toys' head code is read in its own picture; only then can a toy's pieces be listed.
	_todo.append_array([_add_pad, _add_water, func() -> void: load(TownToy.HEAD_CODE), _queue_toys.bind(looks)])


## One piece of what is left to build.
func step() -> void:
	if not _todo.is_empty():
		var piece: Callable = _todo.pop_front()
		piece.call()


func left() -> int:
	return _todo.size()


## The node that holds this car's toy.
func holder_of(id: String) -> Node3D:
	return _holders[id]


## How far the show light is on, 0 day to 1 evening.
func light(dark: float) -> void:
	paint.set_shader_parameter("show", dark)
	whale_paint.set_shader_parameter("show", dark)


## Puts the cars that stand, first place first (cast.who), on their steps and the pad; nobody else shows.
func arrange(ids: Array[String]) -> void:
	while left() > 0:
		step()
	var spots := Cast.spots(_steps)
	toys.clear()
	_arms.clear()
	for id: String in _holders:
		var at := ids.find(id)
		var holder := _holders[id]
		holder.visible = at >= 0 and at < 4
		_vehicles[id].visible = holder.visible
		if not holder.visible:
			continue
		_vehicles[id].position = PARKED[at]
		_vehicles[id].rotation.y = PARKED_TURN[at]
		holder.get_parent().remove_child(holder)
		if at < spots.size():
			raft.add_child(holder)
			holder.position = Vector3(spots[at].x, spots[at].y, 0.15)
		else:
			pad.add_child(holder)
			holder.position = Vector3(0, 0.19, 0)
	for id in ids:
		var toy := _holders[id].get_child(0) as Node3D
		toys.append(toy)
		_arms.append_array([toy.get_node("ArmRight") as Node3D, toy.get_node("ArmLeft") as Node3D])
	pad.visible = ids.size() > spots.size()


func _mesh(parent: Node, mesh: Mesh) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = paint
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)
	return out


func _add_whale() -> void:
	add_child(whale)
	var body := Kept.mesh(&"whale_body", func() -> ArrayMesh:
		var m := Models.Mesher.new()
		Shapes.body(m)
		return m.mesh(Kept.kit().material))
	_mesh(whale, body).material_override = whale_paint
	whale.basis = Basis(Vector3.UP, Whale.TURN_RAD)
	whale.position = Basis(Vector3.UP, Whale.TURN_RAD) * Whale.ASIDE + Vector3.UP * Shapes.WHALE_HEIGHT
	_blowhole = whale.transform * Shapes.on_skin(Whale.BLOWHOLE)


func _add_raft() -> void:
	add_child(raft)
	_mesh(raft, Cast.raft(_steps, paint))


func _add_number(place: int) -> void:
	raft.add_child(Cast.number(place, Cast.spots(_steps)[place]))


func _add_pad() -> void:
	add_child(pad)
	pad.position = PAD_AT
	_mesh(pad, Cast.pad(paint))


# A toy is too much for one picture, so its meshes are made in pieces first; the vehicle's body is the race's own,
# made here only where the race has not kept it.
func _queue_toys(looks: Array[CarLook]) -> void:
	var pieces: Array[Callable] = []
	for look in looks:
		pieces.append_array(_maker.fine_steps(look, true, false))
		pieces.append(_add_toy.bind(look))
		pieces.append_array(Vehicles.body_pieces(look.animal, look.ink()))
		pieces.append(_add_vehicle.bind(look))
	pieces.append_array(_todo)
	_todo = pieces


func _add_water() -> void:
	add_child(water)
	water.pose(_blowhole, 0.0, 0.0)


func _add_toy(look: CarLook) -> void:
	var holder := Node3D.new()
	holder.visible = false
	var toy := _maker.make(look, true)
	toy.scale = Vector3.ONE * TOY_SIZE
	holder.add_child(toy)
	for child in toy.get_children():
		(child as MeshInstance3D).material_override = paint
	add_child(holder)
	_holders[look.id] = holder


## The race's own kept meshes, as they are: joining them into one would read them back from the graphics card, which
## waits on it. Three draws a car: the body, its wheels together and the key.
func _add_vehicle(look: CarLook) -> void:
	var car := Node3D.new()
	car.visible = false
	car.scale = Vector3.ONE * VEHICLE_SIZE
	add_child(car)
	var kind := Table.of(look.animal)
	_mesh(car, Vehicles.body_mesh(look.animal, look.ink()))
	var wheels := MultiMesh.new()
	wheels.transform_format = MultiMesh.TRANSFORM_3D
	wheels.mesh = Cars.wheel_mesh()
	wheels.instance_count = kind.wheels.size()
	for i in kind.wheels.size():
		wheels.set_instance_transform(i, kind.wheels[i])
	var four := MultiMeshInstance3D.new()
	four.multimesh = wheels
	four.material_override = paint
	four.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(four)
	_mesh(car, Cars.key_mesh()).position = kind.key_at
	_vehicles[look.id] = car


## How far up the stream has pushed, 0 on the whale's back to 1 (a little over it on the way).
static func risen(t_s: float) -> float:
	var up := clampf((t_s - UP.x) / UP.y, 0.0, 1.0) - 1.0
	var pushed := 1.0 + 2.2 * up * up * up + 1.2 * up * up
	return pushed * (1.0 - smoothstep(DOWN.x, DOWN.x + DOWN.y, t_s))


func pose(t_s: float) -> void:
	var breath := sin(PI * clampf(t_s / BREATH_S, 0.0, 1.0))
	whale.scale = Vector3(1.0 + BREATH_SHARE * 0.5 * breath, 1.0 + BREATH_SHARE * breath,
		1.0 + BREATH_SHARE * 0.5 * breath)
	var up := risen(t_s)
	var pulse := PULSE_UNITS * sin(TAU * t_s / PULSE_S) * up
	var high := STREAM_GAP * up + pulse
	raft.position = _blowhole + Vector3(0, DECK + high, 0)
	raft.rotation.z = TILT_RAD * sin(TAU * t_s / PULSE_S * 0.5 + 0.7) * up
	# Up to just inside the deck, so that no gap shows.
	water.pose(_blowhole, maxf(high, 0.0) + 0.06 if up > 0.01 else 0.0, t_s)
	pad.position.y = PAD_AT.y + 0.06 * sin(TAU * t_s / PULSE_S + 1.2)
	for i in toys.size():
		_cheer(toys[i], i, t_s)


# First jumps with both arms up, second and third cheer a little, a fourth claps.
func _cheer(toy: Node3D, place: int, t_s: float) -> void:
	var wave := sin(t_s * 7.0 + place * 1.7)
	toy.position.y = 0.0
	if place == 0:
		toy.position.y = 0.3 * absf(sin(t_s * 4.5))
	elif place < _steps:
		toy.position.y = 0.09 * absf(sin(t_s * 4.0 + place))
	for side in 2:
		var arm := _arms[place * 2 + side]
		if place < _steps:
			arm.transform = TownToy.arm_at(side, (0.93 if place == 0 else 0.74) + 0.07 * wave, true)
		else:
			var x := -1.0 if side == 0 else 1.0
			var from := TownToy.SHOULDER * Vector3(x, 1, 1)
			var way := Vector3(x * (0.3 + 0.38 * absf(sin(t_s * 7.5))), 1.15, 1.25) - from
			var long := way.length() / (TownToy.HANDS_UP[side] - from).length()
			arm.transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized()))
				* Basis.from_scale(Vector3(1, long, 1)), from)
