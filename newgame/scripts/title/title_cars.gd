## The four rally cars that race across the title, their drivers and the road they drive on. The road lies below the
## lawn, so that no driver covers a trophy floor: the lawn in front of the towers ends at z = ROAD.x, where this mesh's
## grass bank takes over and carries everything from there toward the camera. All of it is worked out from the seconds
## since the pack set off.
extends Node3D

const Step := preload("res://scripts/town/town_step.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## Read with load(), not preload: it brings in the animals' heads.
const DRIVERS := "res://scripts/title/title_drivers.gd"
## How long the race takes: by then even the last car has left the widest picture.
const LASTS_S := 3.5
## What the road's mesh covers in depth: from the lawn's edge, where the bank begins, to the near edge of the near curb.
const ROAD := Vector2(3.6, 11.0)
## How high the road lies; the lawn is at 0.
const ROAD_Y := -2.0
## Where the bank meets the road's level, and the asphalt between its two curbs.
const BANK_END_Z := 5.4
const ASPHALT := Vector2(5.8, 10.8)
const LANES: Array[float] = [7.2, 9.4]
## Past every picture, so that the road never shows an end; curbs and flowers stop sooner, out of sight.
const HALF_X := 90.0
const CURB_HALF_X := 32.0
## The white dashes along the middle of the road, three units apart, as far as the curbs.
const DASHES := 22
## The lawn in front of the road reaches under the camera, so no screen's corner shows sky below it.
const VERGE_Z := 60.0
## Where bushes stand in that lawn, each with blossoms at its foot: beside and between the buttons.
const FRONT: Array[Vector2] = [Vector2(-21, 15), Vector2(-15.5, 19), Vector2(-9.5, 14.4), Vector2(-3, 20.5),
	Vector2(3.5, 14.6), Vector2(9.5, 20), Vector2(14.5, 15), Vector2(19.5, 18.5)]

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
## Red and cream curbs, the earth beside the asphalt and the two greens of bank and verge.
const CURB_RED := Color("#e8574a")
const EARTH := Color("#d9bd86")
const BANK := Color("#77bb60")
const VERGE := Color("#9ad07f")
const BLOSSOMS: Array[Color] = [Color("#ffffff"), Color("#ffd447"), Color("#ff9ec4")]

var _kit := Kit.new()
var _parts := SpeedCars.new(_kit)
var _drivers: GDScript
## Each car's driver, by the car's number.
var _driver_meshes: Dictionary[int, ArrayMesh] = {}
## The two MultiMeshes' numbers, written in place: nothing is made anew for a picture.
var _wheel_data := PackedFloat32Array()
var _dust_data := PackedFloat32Array()


## What is left to build, one small piece each, in any order.
func steps() -> Array[Step]:
	# Read on a thread while the street is built, so that no picture stops for it.
	if _drivers == null:
		ResourceLoader.load_threaded_request(DRIVERS)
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
	return ROAD_Y + CAR_SIZE * TALLEST + BOB


func _car_x(i: int, race_s: float) -> float:
	return START_X[i] + SPEED * race_s + sin(race_s * 2.3 + i * 2.1) * 0.6


## Which way car `i` points and how large it is: a rally car slides a little, its nose turning toward us and back.
func _heading(i: int, race_s: float) -> Basis:
	var slide := sin(race_s * 4.0 + i * 1.7) * 0.11 - 0.1
	return (Basis(Vector3.UP, slide) * Basis.looking_at(Vector3.RIGHT)).scaled(Vector3.ONE * CAR_SIZE)


func _pose_car(car: MeshInstance3D, i: int, race_s: float) -> void:
	var bump := race_s * 11.0 + i * 1.9
	var at := Vector3(_car_x(i, race_s), ROAD_Y + BOB * absf(sin(bump)), LANES[LANE_OF[i]])
	car.transform = Transform3D(_heading(i, race_s) * Basis(Vector3.RIGHT, sin(bump) * 0.025), at)
	var arm := car.get_node_or_null("Arm") as MeshInstance3D
	if arm != null:
		var lean := 0.8 + 0.3 * sin(race_s * 13.0)
		arm.basis = _driver().basis * Basis(Vector3.BACK, lean)


func _pose_wheels(many: MultiMesh, race_s: float) -> void:
	var spin := Basis(Vector3.RIGHT, -fposmod(race_s * SPEED / CarParts.WHEEL_RADIUS, TAU))
	for i in COLORS.size():
		var ground := Transform3D(_heading(i, race_s), Vector3(_car_x(i, race_s), ROAD_Y, LANES[LANE_OF[i]]))
		for w in 4:
			_write(_wheel_data, (i * 4 + w) * 12, ground * Transform3D(spin, CarParts.WHEEL_AT[w]))
	many.buffer = _wheel_data


## Puffs that leave the back of each car, grow, lift and thin out.
func _pose_dust(many: MultiMesh, race_s: float) -> void:
	for i in COLORS.size():
		var x := _car_x(i, race_s)
		for k in PUFFS_A_CAR:
			var age := fposmod(race_s * 3.0 + k / float(PUFFS_A_CAR) + i * 0.37, 1.0)
			var at := Vector3(x - 1.5 - age * 3.2, ROAD_Y + 0.3 + age * 0.8 + 0.2 * sin(k * 2.4),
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
	var m := Models.Mesher.new()
	m.add_mesh(_parts.body_mesh(color), Transform3D.IDENTITY)
	_build_driver(i)
	m.add_mesh(_driver_meshes[i], _driver())
	_dress(m, color, i == WAVES)
	var car := _kit.instance(m.mesh(_kit.material), "Car%d" % i, false, self)
	car.visible = false
	if i == WAVES:
		var arm := _kit.instance(_arm_mesh(color), "Arm", false, car)
		arm.position = _driver() * SHOULDER


## The drivers' code, taken in a step of its own unless a driver is built first: what the thread has read, waiting for
## it if need be.
func _read_drivers() -> void:
	if _drivers != null:
		return
	var asked := ResourceLoader.load_threaded_get_status(DRIVERS) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	_drivers = (ResourceLoader.load_threaded_get(DRIVERS) if asked else load(DRIVERS)) as GDScript


## Each driver in a step of its own, unless its car is built first.
func _build_driver(i: int) -> void:
	if _driver_meshes.has(i):
		return
	_read_drivers()
	var driver: ArrayMesh = _drivers.call("mesh", COLORS[i], _kit.material)
	_driver_meshes[i] = driver


## What makes it a rally car: round number plates on the doors, a wing at the back, mittens at the front of the seat
## (one where the other hand is up waving), and the shade painted under it.
func _dress(m: Models.Mesher, color: Color, one_hand: bool) -> void:
	var side := Basis(Vector3.BACK, PI / 2.0)
	for x: float in [-0.95, 0.95]:
		m.cylinder(Vector3(x, 0.78, 0.05), Vector3(0.38, 0.38, 0.08), Kit.WHITE, 8, side)
		m.cylinder(Vector3(x * 1.035, 0.78, 0.05), Vector3(0.17, 0.17, 0.05), color.darkened(0.45), 6, side)
	for x: float in [-0.55, 0.55]:
		m.box(Vector3(x, 1.4, 1.75), Vector3(0.14, 0.45, 0.14), Kit.INK)
	m.box(Vector3(0, 1.68, 1.82), Vector3(1.75, 0.13, 0.5), color.darkened(0.3))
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
	var blank: Array[Transform3D] = []
	blank.resize(COLORS.size() * 4)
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


## The bank down from the lawn, the rally road with its curbs, and the flowering verge in front, all one mesh.
func _add_road() -> void:
	if has_node("Road"):
		return
	var m := Models.Mesher.new()
	# The bank, with a light lip where it leaves the lawn.
	_band(m, Vector2(ROAD.x, ROAD.x + 0.22), Vector2(0.0, -0.12), VERGE.lightened(0.12))
	_band(m, Vector2(ROAD.x + 0.22, BANK_END_Z), Vector2(-0.12, ROAD_Y), BANK)
	_band(m, Vector2(BANK_END_Z, ASPHALT.x), Vector2(ROAD_Y, ROAD_Y), EARTH)
	_band(m, ASPHALT, Vector2(ROAD_Y, ROAD_Y), Kit.ROAD)
	_band(m, Vector2(ASPHALT.y, VERGE_Z), Vector2(ROAD_Y, ROAD_Y), VERGE)
	_add_curbs(m)
	var middle := (ASPHALT.x + ASPHALT.y) * 0.5
	for i in DASHES:
		var x := -CURB_HALF_X + i * 3.0
		m.quad([Vector3(x, ROAD_Y + 0.02, middle - 0.09), Vector3(x + 1.5, ROAD_Y + 0.02, middle - 0.09),
			Vector3(x + 1.5, ROAD_Y + 0.02, middle + 0.09), Vector3(x, ROAD_Y + 0.02, middle + 0.09)], Kit.WHITE)
	_add_green(m)
	_kit.instance(m.mesh(_kit.material), "Road", false, self)


## A strip across the whole width: z.x at height y.x to z.y at height y.y.
func _band(m: Models.Mesher, z: Vector2, y: Vector2, color: Color) -> void:
	m.quad([Vector3(-HALF_X, y.x, z.x), Vector3(HALF_X, y.x, z.x), Vector3(HALF_X, y.y, z.y),
		Vector3(-HALF_X, y.y, z.y)], color)


## Red and cream in turn, a top and the face toward us. One pair is worked out and then only copied along.
func _add_curbs(m: Models.Mesher) -> void:
	var high := ROAD_Y + 0.12
	var pair := Models.Mesher.new()
	for i in 2:
		var color := CURB_RED if i == 0 else Kit.WHITE
		for z: float in [ASPHALT.x, ASPHALT.y]:
			pair.quad([Vector3(i, high, z - 0.2), Vector3(i + 1, high, z - 0.2), Vector3(i + 1, high, z + 0.2),
				Vector3(i, high, z + 0.2)], color)
			pair.quad([Vector3(i, high, z + 0.2), Vector3(i + 1, high, z + 0.2), Vector3(i + 1, ROAD_Y, z + 0.2),
				Vector3(i, ROAD_Y, z + 0.2)], color.darkened(0.2), Vector3.BACK)
	var copy := pair.mesh(null)
	for i in int(CURB_HALF_X):
		m.add_mesh(copy, Transform3D(Basis.IDENTITY, Vector3(-CURB_HALF_X + i * 2.0, 0, 0)))


## Five pointed petals round a middle, standing up to face the camera.
func _flower(color: Color) -> ArrayMesh:
	var m := Models.Mesher.new()
	var heart := Color("#f2913d") if color != BLOSSOMS[2] else Color("#ffd447")
	for i in 5:
		var a := TAU * i / 5.0
		var tip := Vector3(sin(a), cos(a), 0) * 0.3
		var left := Vector3(sin(a - 0.62), cos(a - 0.62), 0) * 0.19
		var right := Vector3(sin(a + 0.62), cos(a + 0.62), 0) * 0.19
		m.flat(Vector3.ZERO, left, tip, color, Vector3.BACK)
		m.flat(Vector3.ZERO, tip, right, color, Vector3.BACK)
		var next := Vector3(sin(a + TAU / 5.0), cos(a + TAU / 5.0), 0) * 0.09
		var here := Vector3(sin(a), cos(a), 0) * 0.09
		m.flat(Vector3(0, 0, 0.02), here + Vector3(0, 0, 0.02), next + Vector3(0, 0, 0.02), heart, Vector3.BACK)
	return m.mesh(null)


## Two balls of leaves, the large and the small one with these corners round and rings.
func _bush(large: Vector2i, small: Vector2i) -> ArrayMesh:
	var bush := Models.Mesher.new()
	bush.ball(Vector3.ZERO, Vector3(0.75, 0.55, 0.5), Kit.LEAVES, large)
	bush.ball(Vector3(0.6, -0.15, 0.2), Vector3(0.45, 0.36, 0.35), Kit.LEAVES.lightened(0.12), small)
	return bush.mesh(null)


## Bushes and blossoms on the bank, and blossoms in the verge: spread by the golden ratio, the same every time. The
## bank's bushes are far off, behind the road, and coarser than the ones in front.
func _add_green(m: Models.Mesher) -> void:
	var far_clump := _bush(Vector2i(6, 3), Vector2i(5, 3))
	var clump := _bush(Vector2i(7, 4), Vector2i(6, 3))
	var blossoms: Array[ArrayMesh] = []
	for color in BLOSSOMS:
		blossoms.append(_flower(color))
	for i in 12:
		var share := fposmod(i * 0.618, 1.0)
		var at := Vector3(-27.0 + i * 4.8 + share, -0.95 - share * 0.35, 4.55 + share * 0.3)
		m.add_mesh(far_clump, Transform3D(Basis.IDENTITY, at))
	for i in 24:
		var share := fposmod(i * 0.618, 1.0)
		var down := 0.15 + 0.75 * fposmod(i * 0.381, 1.0)
		var at := Vector3(-27.0 + i * 2.3 + share, ROAD_Y * down, lerpf(ROAD.x + 0.22, BANK_END_Z, down) + 0.1)
		m.add_mesh(blossoms[i % 3], Transform3D(Basis.IDENTITY, at))
	for i in 14:
		var share := fposmod(i * 0.618, 1.0)
		var at := Vector3(-26.0 + i * 4.0 + share * 2.0, ROAD_Y + 0.18, 11.9 + share * 1.6)
		m.add_mesh(blossoms[(i + 1) % 3], Transform3D(Basis.IDENTITY, at))
	for i in FRONT.size():
		var foot := Vector3(FRONT[i].x, ROAD_Y, FRONT[i].y)
		m.add_mesh(clump, Transform3D(Basis.from_scale(Vector3.ONE * (1.5 + 0.2 * (i % 3))), foot))
		for k in 2:
			var by := foot + Vector3(1.9 - k * 3.3, 0.35, 0.6 + k * 0.3)
			m.add_mesh(blossoms[(i + k) % 3], Transform3D(Basis.from_scale(Vector3.ONE * 1.5), by))
