## The four rally cars that race across the title, each the vehicle of its color's animal, their drivers, and the road
## they drive on (title_road.gd). All of it is worked out from the seconds since the pack set off.
extends Node3D

const Step := preload("res://scripts/town/town_step.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const TitleRoad := preload("res://scripts/title/title_road.gd")
## The drivers' code is read by it, on a thread: it brings in the animals' heads.
const TitleAhead := preload("res://scripts/title/title_ahead.gd")
## How long the race takes: by then even the last car has left the widest picture.
const LASTS_S := 3.5
## The depth of the two lanes on the road.
const LANES: Array[float] = [7.2, 9.4]

## Each car from the one in front: its color, its lane and where it is as the pack sets off.
const COLORS: Array[int] = [5, 6, 7, 4]
const LANE_OF: Array[int] = [1, 0, 1, 0]
const START_X: Array[float] = [-25.0, -29.5, -34.0, -38.5]
const SPEED := 18.5
const CAR_SIZE := 0.7
## How high the springs lift a car, in the town's units.
const BOB := 0.07
## The top of the tallest driver's ears over the road, in the car's own units.
const TALLEST := 4.3
const DRIVER_SIZE := 1.25
## The drivers turn from straight at us this far toward where they drive, and look up a little.
const DRIVER_AHEAD := 0.6
const DRIVER_UP := 0.22
## The car whose driver waves, and the shoulder of that arm in the driver's own units.
const WAVES := 0
const SHOULDER := Vector3(-0.55, 0.45, 0.05)
const PUFFS_A_CAR := 6
const DUST := Color(0.93, 0.8, 0.56, 0.95)

var _kit := Kit.new()
var _parts := SpeedCars.new(_kit)
## Each car's wheels, by the car's number, as its vehicle has them.
var _wheels_of: Array[Array] = []
var _drivers: GDScript
## Each car's driver, by the car's number.
var _driver_meshes: Dictionary[int, ArrayMesh] = {}
## The two MultiMeshes' numbers, written in place: nothing is made anew for a picture.
var _wheel_data := PackedFloat32Array()
var _dust_data := PackedFloat32Array()
## Whether the pack was seen when it was last placed.
var _racing := false


## What is left to build, one small piece each, in any order.
func steps() -> Array[Step]:
	# Read on a thread while the street is built, so that no picture stops for it.
	TitleAhead.ask()
	var out: Array[Step] = [Step.new("title_road", _add_road, true), Step.new("title_driver_code", _read_drivers)]
	for i in COLORS.size():
		out.append(Step.new("title_driver", _build_driver.bind(i)))
		out.append(Step.new("title_car", _add_car.bind(i)))
	out.append(Step.new("title_wheels", _add_wheels))
	out.append(Step.new("title_dust", _add_dust))
	return out


## `race_s` seconds since the pack set off; before that and past LASTS_S none of the pack is seen.
func pose(race_s: float) -> void:
	var racing := race_s >= 0.0 and race_s <= LASTS_S
	# Every part of the pack is built unseen.
	if not racing and not _racing:
		return
	_racing = racing
	for i in COLORS.size():
		var car := get_node_or_null("Car%d" % i) as MeshInstance3D
		if car != null:
			car.visible = racing
			if racing:
				_pose_car(car, i, race_s)
	var wheels := get_node_or_null("Wheels") as MultiMeshInstance3D
	if wheels != null:
		wheels.visible = racing
		if racing:
			_pose_wheels(wheels.multimesh, race_s)
	var dust := get_node_or_null("Dust") as MultiMeshInstance3D
	if dust != null:
		dust.visible = racing
		if racing:
			_pose_dust(dust.multimesh, race_s)


## The highest point of a driver, in this node's height.
func top_y() -> float:
	return TitleRoad.Y + CAR_SIZE * TALLEST + BOB


func _car_x(i: int, race_s: float) -> float:
	return START_X[i] + SPEED * race_s + sin(race_s * 2.3 + i * 2.1) * 0.6


## Which way car `i` points and how large it is: a rally car slides a little, its nose turning toward us and back.
func _heading(i: int, race_s: float) -> Basis:
	var slide := sin(race_s * 4.0 + i * 1.7) * 0.11 - 0.1
	return (Basis(Vector3.UP, slide) * Basis.looking_at(Vector3.RIGHT)).scaled(Vector3.ONE * CAR_SIZE)


func _pose_car(car: MeshInstance3D, i: int, race_s: float) -> void:
	var bump := race_s * 11.0 + i * 1.9
	var at := Vector3(_car_x(i, race_s), TitleRoad.Y + BOB * absf(sin(bump)), LANES[LANE_OF[i]])
	car.transform = Transform3D(_heading(i, race_s) * Basis(Vector3.RIGHT, sin(bump) * 0.025), at)
	var arm := car.get_node_or_null("Arm") as MeshInstance3D
	if arm != null:
		var lean := 0.8 + 0.3 * sin(race_s * 13.0)
		arm.basis = _driver().basis * Basis(Vector3.BACK, lean)


func _pose_wheels(many: MultiMesh, race_s: float) -> void:
	var number := 0
	for i in COLORS.size():
		var ground := Transform3D(_heading(i, race_s), Vector3(_car_x(i, race_s), TitleRoad.Y, LANES[LANE_OF[i]]))
		for at: Transform3D in _wheels_of[i]:
			var radius := CarParts.WHEEL_RADIUS * at.basis.y.y
			var spin := Basis(Vector3.RIGHT, -fposmod(race_s * SPEED / radius, TAU))
			_write(_wheel_data, number * 12, ground * Transform3D(spin * at.basis, at.origin))
			number += 1
	many.buffer = _wheel_data


## Puffs that leave the back of each car, grow, lift and thin out.
func _pose_dust(many: MultiMesh, race_s: float) -> void:
	for i in COLORS.size():
		var x := _car_x(i, race_s)
		for k in PUFFS_A_CAR:
			var age := fposmod(race_s * 3.0 + k / float(PUFFS_A_CAR) + i * 0.37, 1.0)
			var at := Vector3(x - 1.5 - age * 3.2, TitleRoad.Y + 0.3 + age * 0.8 + 0.2 * sin(k * 2.4),
				LANES[LANE_OF[i]] + sin(k * 4.1) * 0.6)
			var size := (0.2 + age * 0.4) * (1.0 - smoothstep(0.7, 1.0, age))
			var number := i * PUFFS_A_CAR + k
			_write(_dust_data, number * 16, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
			_dust_data[number * 16 + 15] = DUST.a * (1.0 - age * 0.8)
	many.buffer = _dust_data


## One place of a MultiMesh's numbers: the transform's three rows, the origin in the fourth column.
static func _write(data: PackedFloat32Array, at: int, t: Transform3D) -> void:
	for row in 3:
		data[at + row * 4] = t.basis.x[row]
		data[at + row * 4 + 1] = t.basis.y[row]
		data[at + row * 4 + 2] = t.basis.z[row]
		data[at + row * 4 + 3] = t.origin[row]


## Where a driver sits in the car's own units.
func _driver() -> Transform3D:
	var car := Basis.looking_at(Vector3.RIGHT)
	var faces := Basis(Vector3.UP, DRIVER_AHEAD) * Basis(Vector3.RIGHT, -DRIVER_UP)
	return Transform3D((car.inverse() * faces).scaled(Vector3.ONE * DRIVER_SIZE), CarParts.DRIVER_AT)


## A car with its driver and its painted shade, all one mesh.
func _add_car(i: int) -> void:
	if has_node("Car%d" % i):
		return
	var color := PlayerColors.of(COLORS[i])
	_read_drivers()
	var m: Models.Mesher = _drivers.call("vehicle", COLORS[i])
	_build_driver(i)
	m.add_mesh(_driver_meshes[i], _driver())
	_dress(m, i == WAVES)
	var car := _kit.instance(m.mesh(_kit.material), "Car%d" % i, false, self)
	car.visible = false
	if i == WAVES:
		var arm := _kit.instance(_arm_mesh(color), "Arm", false, car)
		arm.position = _driver() * SHOULDER


## The drivers' code, taken in a step of its own unless a driver is built first.
func _read_drivers() -> void:
	_drivers = TitleAhead.take()


## Each driver in a step of its own, unless its car is built first.
func _build_driver(i: int) -> void:
	if _driver_meshes.has(i):
		return
	_read_drivers()
	var driver: ArrayMesh = _drivers.call("mesh", COLORS[i], _kit.material)
	_driver_meshes[i] = driver


## The driver's mittens at the front of the seat (one where the other hand is up waving), and the shade painted under
## the car.
func _dress(m: Models.Mesher, one_hand: bool) -> void:
	for x: float in ([0.5] if one_hand else [-0.5, 0.5]):
		m.ball(Vector3(x, 1.38, -0.42), Vector3.ONE * 0.23, Kit.WHITE, Vector2i(6, 3))
	m.disc(Vector3(0, 0.02, 0), Vector2(1.5, 2.45), Kit.ROAD.darkened(0.22))


func _arm_mesh(color: Color) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.cylinder(Vector3(0, 0.62, 0), Vector3(0.21, 0.17, 1.24), color.darkened(0.15), 8)
	m.cylinder(Vector3(0, 1.22, 0), Vector3(0.23, 0.23, 0.14), Kit.WHITE, 8)
	m.ball(Vector3(0, 1.5, 0), Vector3(0.32, 0.34, 0.24), Kit.WHITE, Vector2i(8, 5))
	return m.mesh(_kit.material)


func _add_wheels() -> void:
	if has_node("Wheels"):
		return
	_read_drivers()
	var blank: Array[Transform3D] = []
	for color in COLORS:
		var own: Array[Transform3D] = _drivers.call("wheels", color)
		_wheels_of.append(own)
	for own: Array in _wheels_of:
		blank.append_array(own)
	blank.fill(Transform3D.IDENTITY)
	_kit.multi(_parts.wheel_mesh(), "Wheels", blank, false, self).visible = false
	_wheel_data.resize(blank.size() * 12)


func _add_dust() -> void:
	if has_node("Dust"):
		return
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = _soft_round()
	# A flat square that faces the camera's side: soft and round for two triangles a puff.
	var square := QuadMesh.new()
	square.size = Vector2(2.6, 2.6)
	square.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = square
	many.instance_count = COLORS.size() * PUFFS_A_CAR
	_dust_data.resize(many.instance_count * 16)
	for i in many.instance_count:
		for part in 3:
			_dust_data[i * 16 + 12 + part] = DUST[part]
	var dust := MultiMeshInstance3D.new()
	dust.name = "Dust"
	dust.multimesh = many
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.custom_aabb = AABB(Vector3(-50, -5, 0), Vector3(100, 10, 15))
	dust.visible = false
	add_child(dust)


## White, full in the middle and thinning to nothing at the rim.
func _soft_round() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	var out := GradientTexture2D.new()
	out.gradient = fade
	out.fill = GradientTexture2D.FILL_RADIAL
	out.fill_from = Vector2(0.5, 0.5)
	out.fill_to = Vector2(1.0, 0.5)
	return out


func _add_road() -> void:
	if not has_node("Road"):
		_kit.instance(TitleRoad.mesh(_kit), "Road", false, self)
