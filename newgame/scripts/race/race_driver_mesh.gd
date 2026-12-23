## Every driver mesh of a race, one per car and pose, all built at once so that a change of pose only swaps the mesh.
## Plain is speed_cars.gd's driver; the others add arms with white hands and another face. In a mesh's units the face
## looks toward +Z and +X is the driver's left.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")

## Where the arms start: inside the torso, the driver's right one mirrored.
const SHOULDER := Vector3(0.5, 0.45, 0.0)
const HAND_RADIUS := 0.42
## An arm thins a little from the shoulder to the hand.
const ARM_RADII := Vector2(0.24, 0.21)
## Darker than the torso, so that an arm stands out against its own car.
const ARM_SHADE := 0.3
## Where the hands are, the driver's right one first. Turn is written for a bend to the right: both hands on a wheel
## that is turned, the inner one low.
const TURN_HANDS: Array[Vector3] = [Vector3(-1.2, 0.35, 0.65), Vector3(1.15, 1.35, 0.65)]
## Thrown forward, to hold on.
const BUMP_HANDS: Array[Vector3] = [Vector3(-1.15, 0.65, 1.1), Vector3(1.15, 0.65, 1.1)]
## Flung out, not level with each other.
const BUMPED_HANDS: Array[Vector3] = [Vector3(-1.3, 1.45, 0.0), Vector3(1.25, 0.45, 0.0)]
## Beside the head, no wider: the TV's room holds every pose, and wider hands push the cars at its edges inward.
const GAIN_HANDS: Array[Vector3] = [Vector3(-1.25, 1.78, 0.0), Vector3(1.25, 1.78, 0.0)]
## The left one goes on up over the head, no higher than the tallest hat: Back stands over the road's far corner.
const WIN_HANDS: Array[Vector3] = [Vector3(-1.25, 1.78, 0.0), Vector3(0.65, 2.42, 0.15)]
## How far the head looks into a bend, about its own upright middle: it keeps its place.
const TURN_YAW_DEG := 30.0
## A turn to the left has its own slot after the kinds, of which TURN stands for the right one.
const LEFT_SLOT := DriverState.Kind.WIN + 1

var _material: Material
var _meshes: Dictionary[String, Array] = {}


func _init(kit: Kit, looks: Array[CarLook]) -> void:
	_material = kit.material
	var cars := SpeedCars.new(kit)
	for look in looks:
		var color := Kit.COLORS[look.color]
		var slots: Array[ArrayMesh] = []
		slots.resize(LEFT_SLOT + 1)
		slots[DriverState.Kind.PLAIN] = cars.driver_mesh(color, look.hat)
		slots[DriverState.Kind.TURN] = _posed(look, DriverState.Kind.TURN, 1)
		slots[LEFT_SLOT] = _posed(look, DriverState.Kind.TURN, -1)
		for pose: DriverState.Kind in [DriverState.Kind.GAIN, DriverState.Kind.BUMP, DriverState.Kind.BUMPED,
				DriverState.Kind.WIN]:
			slots[pose] = _posed(look, pose, 1)
		_meshes[look.id] = slots


## The mesh of car `id` in `pose`. `side` is race_driver_state.gd's and counts for a turn only; a turn that leans to
## neither side is plain.
func mesh_of(id: String, pose: DriverState.Kind, side: int) -> ArrayMesh:
	var slot: int = pose
	if pose == DriverState.Kind.TURN and side <= 0:
		slot = LEFT_SLOT if side < 0 else DriverState.Kind.PLAIN
	return _meshes[id][slot]


# `side` mirrors the pose: 1 as written, -1 the other way round.
func _posed(look: CarLook, pose: DriverState.Kind, side: int) -> ArrayMesh:
	var color := Kit.COLORS[look.color]
	var body := Models.Mesher.new()
	SpeedCars.add_torso(body, color)
	for hand in _hands(pose):
		_add_arm(body, color, hand * Vector3(side, 1, 1))
	var head := Models.Mesher.new()
	SpeedCars.add_skull(head, color)
	_add_face(head, pose)
	SpeedCars.add_hat(head, color, look.hat)
	# The driver's right is -X, which a turn about +Y by a negative angle brings the face to.
	var yaw := deg_to_rad(-TURN_YAW_DEG * side) if pose == DriverState.Kind.TURN else 0.0
	return _joined(body.mesh(_material), head.mesh(_material), Basis(Vector3.UP, yaw))


static func _hands(pose: DriverState.Kind) -> Array[Vector3]:
	match pose:
		DriverState.Kind.TURN:
			return TURN_HANDS
		DriverState.Kind.BUMP:
			return BUMP_HANDS
		DriverState.Kind.BUMPED:
			return BUMPED_HANDS
		DriverState.Kind.GAIN:
			return GAIN_HANDS
		_:
			return WIN_HANDS


static func _add_arm(m: Models.Mesher, color: Color, to: Vector3) -> void:
	var from := SHOULDER * Vector3(signf(to.x), 1, 1)
	var way := to - from
	m.cylinder(from + way * 0.5, Vector3(ARM_RADII.x, ARM_RADII.y, way.length()), color.darkened(ARM_SHADE), 8,
		Basis(Quaternion(Vector3.UP, way.normalized())))
	m.ball(to, Vector3.ONE * HAND_RADIUS, Kit.WHITE, Vector2i(10, 6))


static func _add_face(m: Models.Mesher, pose: DriverState.Kind) -> void:
	for x: float in [-SpeedCars.EYE_X, SpeedCars.EYE_X]:
		_add_eye(m, pose, x)
		SpeedCars.add_cheek(m, x)
	_add_mouth(m, pose)


# Shapes and sizes are those of the approved sketch.
static func _add_eye(m: Models.Mesher, pose: DriverState.Kind, x: float) -> void:
	var eye := SpeedCars.HEAD_AT + Vector3(x, 0.08, 0.9)
	match pose:
		DriverState.Kind.GAIN, DriverState.Kind.WIN:
			# Two strokes that meet at the top: an eye shut with laughing.
			for half: float in [-1.0, 1.0]:
				m.box(eye + Vector3(half * 0.09, 0, 0.05), Vector3(0.25, 0.09, 0.09), Kit.INK,
					Basis(Vector3.BACK, -half * 0.7))
		DriverState.Kind.BUMP:
			# Screwed up for the knock.
			m.box(eye + Vector3(0, 0, 0.05), Vector3(0.34, 0.09, 0.09), Kit.INK, Basis(Vector3.BACK, signf(x) * 0.35))
		DriverState.Kind.BUMPED:
			m.ball(eye, Vector3(0.26, 0.3, 0.09), Kit.WHITE, Vector2i(10, 5))
			m.ball(eye + Vector3(0, 0, 0.07), Vector3(0.11, 0.13, 0.06), Kit.INK, Vector2i(8, 4))
		_:
			m.ball(eye, Vector3(0.15, 0.19, 0.09), Kit.INK, Vector2i(8, 4))


static func _add_mouth(m: Models.Mesher, pose: DriverState.Kind) -> void:
	var mouth := SpeedCars.HEAD_AT + SpeedCars.MOUTH_AT
	match pose:
		DriverState.Kind.GAIN, DriverState.Kind.WIN:
			m.ball(mouth, Vector3(0.34, 0.22, 0.11), Kit.INK, Vector2i(10, 5))
			m.ball(mouth + Vector3(0, -0.08, 0.06), Vector3(0.18, 0.09, 0.07), SpeedCars.CHEEK, Vector2i(8, 4))
		DriverState.Kind.BUMP, DriverState.Kind.BUMPED:
			m.ball(mouth, Vector3(0.17, 0.2, 0.11), Kit.INK, Vector2i(8, 4))
		_:
			m.ball(mouth, Vector3(0.24, 0.09, 0.09), Kit.INK, Vector2i(8, 4))


# One surface of the body and the head turned by `turn`.
func _joined(body: ArrayMesh, head: ArrayMesh, turn: Basis) -> ArrayMesh:
	var arrays := body.surface_get_arrays(0)
	var more := head.surface_get_arrays(0)
	# Read back, a mesh has tangents it never had: they would not cover the head's vertices.
	arrays[Mesh.ARRAY_TANGENT] = null
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var head_points: PackedVector3Array = more[Mesh.ARRAY_VERTEX]
	var head_normals: PackedVector3Array = more[Mesh.ARRAY_NORMAL]
	var head_colors: PackedColorArray = more[Mesh.ARRAY_COLOR]
	points.append_array(Transform3D(turn) * head_points)
	normals.append_array(Transform3D(turn) * head_normals)
	colors.append_array(head_colors)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, _material)
	return out
