## Rally's rewards in the stand's units: the gold cup with the player's own car and toy riding on it, the light cup for
## the small ones in front, and the car alone, which is the lesser reward.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const Vehicles := preload("res://scripts/vehicles/vehicle_meshes.gd")
const VehicleTable := preload("res://scripts/vehicles/vehicle_table.gd")
const VehiclePen := preload("res://scripts/vehicles/vehicle_pen.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Stand := preload("res://scripts/town/town_stand.gd")
const TownMesh := preload("res://scripts/town/town_mesh.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const Moment := preload("res://scripts/shape/worker_faces.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const DollHead := preload("res://scripts/toys/doll_head.gd")
const SmallHead := preload("res://scripts/toys/small_head.gd")
const KeptFew := preload("res://scripts/kept_few.gd")

const GOLD := Color("#F5B81F")
const LIGHT_GOLD := Color("#FFD95A")
const DEEP_GOLD := Color("#D8921A")
const TIMBER := Color("#8a5a34")
## The dish the car stands on, over the stand.
const DISH_HIGH := 36.0
## The car against its own size in a race: riding the cup, and alone, where it is much smaller than a cup.
const CAR_ON_CUP := 7.6
const CAR_ALONE := 6.0
const CAR_TURN_DEG := 128.0
const CAR_NOSE_UP_DEG := 9.0

## Eight players' cars are 1.5 MB, their parts and light cups 2.5 MB.
const MOST_CARS_BYTES := 1600000
const MOST_PARTS_BYTES := 2700000

static var _cars_built := KeptFew.new(MOST_CARS_BYTES)
## Meshes that are only parts of others, each made in its own step.
static var _parts := KeptFew.new(MOST_PARTS_BYTES)

var _kit: Kit
var _cars: SpeedCars


func _init(kit: Kit) -> void:
	_kit = kit
	_cars = SpeedCars.new(kit)


func full(look: PlayerLook) -> ArrayMesh:
	return TownMesh.joined([_part(look, true), car(look)],
		[Transform3D.IDENTITY, _car_place(Stand.HIGH + DISH_HIGH + 0.4, CAR_ON_CUP)], _kit.material)


## The cup without what is joined onto it, as a step of its own.
func ready_part(look: PlayerLook, newest: bool) -> void:
	_part(look, newest)


func _part(look: PlayerLook, newest: bool) -> ArrayMesh:
	var key := "%s %s %s" % [look.paint_key(), look.hat, newest]
	if not _parts.has(key):
		_keep(_parts, key, _full_cup(look) if newest else _light_cup(look))
	return _parts.take(key)


static func _keep(store: KeptFew, key: String, mesh: ArrayMesh) -> void:
	store.put(key, mesh, KeptFew.mesh_bytes(mesh))


func _full_cup(look: PlayerLook) -> ArrayMesh:
	var m := Models.Mesher.new()
	Stand.add(m, look.ink(), Stand.GRASS, 17.0)
	# A plinth of wood with a name band in the player's color, then the foot, the knob and the bowl.
	_turned(m, Vector3(13.6, 13.2, 3.4), 4.6, TIMBER.darkened(0.15), 16)
	_turned(m, Vector3(11.2, 11.2, 4.4), 8.0, look.ink(), 16)
	_turned(m, Vector3(11.8, 10.6, 2.0), 12.4, DEEP_GOLD, 16)
	_turned(m, Vector3(9.6, 3.0, 4.6), 14.4, GOLD, 16)
	_turned(m, Vector3(4.6, 4.6, 2.2), 19.0, LIGHT_GOLD, 12)
	_turned(m, Vector3(2.8, 10.8, 4.4), 21.2, DEEP_GOLD, 16)
	_turned(m, Vector3(10.8, 15.0, 4.6), 25.6, GOLD, 20)
	_turned(m, Vector3(15.0, 16.4, 8.4), 30.2, GOLD, 20)
	_turned(m, Vector3(17.8, 17.8, 2.4), Stand.HIGH + DISH_HIGH - 2.0, LIGHT_GOLD, 20)
	for side: float in [-1.0, 1.0]:
		_handle(m, side)
	_star(m)
	return m.mesh(_kit.material)


## The same cup with about 800 triangles: a box of a car in the player's color with their toy's head in few triangles.
func light(look: PlayerLook) -> ArrayMesh:
	return _part(look, false)


func _light_cup(look: PlayerLook) -> ArrayMesh:
	var color := look.ink()
	var m := Models.Mesher.new()
	Stand.add(m, color, Stand.GRASS, 17.0)
	# The same outline as the full cup's, so that it reads as round and not as a flat cone.
	_turned(m, Vector3(13.6, 13.0, 3.4), 4.6, TIMBER.darkened(0.15), 8)
	_turned(m, Vector3(11.2, 11.2, 4.4), 8.0, color, 8)
	_turned(m, Vector3(11.8, 3.6, 9.0), 12.4, DEEP_GOLD, 8)
	_turned(m, Vector3(3.6, 13.0, 6.0), 21.4, DEEP_GOLD, 12)
	_turned(m, Vector3(13.0, 16.4, 12.0), 27.4, GOLD, 12)
	_turned(m, Vector3(17.8, 17.8, 2.4), 39.4, LIGHT_GOLD, 12)
	_star(m)
	for side: float in [-1.0, 1.0]:
		_handle(m, side, 3, 4)
		for z: float in [-7.0, 7.0]:
			m.ball(Vector3(side * 8.0, 44.0, z), Vector3(3.8, 3.8, 3.0), Kit.INK, Vector2i(5, 2))
	m.box(Vector3(0, 46.0, 0), Vector3(14.0, 6.0, 21.0), color)
	var head := Models.Mesher.new()
	SmallHead.add(head, look)
	var sit := Transform3D(Basis.from_scale(Vector3.ONE * 8.0), Vector3(0, 55.0, -2.0))
	return TownMesh.joined([m.mesh(_kit.material), head.mesh(_kit.material)], [Transform3D.IDENTITY, sit],
		_kit.material)


## The light cup's outline with fewer sides and nothing riding on it: a champion's, seen beside their toy.
func plain(color: Color) -> ArrayMesh:
	var m := Models.Mesher.new()
	# A stand of its own: the lots' stand is round enough for its larger size and costs more.
	_turned(m, Vector3(Stand.RADIUS, Stand.RADIUS, Stand.HIGH), 0.0, color, 12)
	m.disc(Vector3(0, Stand.HIGH + 0.1, 0), Vector2(22.0, 22.0), Stand.GRASS, 12)
	_turned(m, Vector3(11.2, 11.2, 8.0), 4.6, color, 8)
	_turned(m, Vector3(11.8, 3.6, 9.0), 12.4, DEEP_GOLD, 8)
	_turned(m, Vector3(3.6, 13.0, 6.0), 21.4, DEEP_GOLD, 8)
	_turned(m, Vector3(13.0, 16.4, 12.0), 27.4, GOLD, 10)
	_turned(m, Vector3(17.8, 17.8, 3.0), 39.4, LIGHT_GOLD, 10)
	for side: float in [-1.0, 1.0]:
		_handle(m, side, 3, 4)
	_star(m)
	return m.mesh(_kit.material)


## The player's own car on its stand, without a cup.
func small_car(look: PlayerLook) -> ArrayMesh:
	var m := Models.Mesher.new()
	Stand.add(m, look.ink(), Stand.GRASS, 14.0)
	return TownMesh.joined([m.mesh(_kit.material), car(look)],
		[Transform3D.IDENTITY, _car_place(Stand.HIGH + 0.4, CAR_ALONE)], _kit.material)


static func _car_place(high: float, size: float) -> Transform3D:
	var turn := Basis(Vector3.UP, deg_to_rad(CAR_TURN_DEG)) * Basis(Vector3.RIGHT, deg_to_rad(CAR_NOSE_UP_DEG))
	return Transform3D(turn, Vector3(0, high, 0)).scaled_local(Vector3.ONE * size)


# A round piece whose foot is at `foot`; shape is (bottom radius, top radius, height).
static func _turned(m: Models.Mesher, shape: Vector3, foot: float, color: Color, sides: int) -> void:
	m.cylinder(Vector3(0, foot + shape.z * 0.5, 0), shape, color, sides)


static func _handle(m: Models.Mesher, side: float, steps := 5, sides := 6) -> void:
	var path: Array[Vector3] = []
	for i in steps + 1:
		var a := lerpf(-1.25, 1.25, float(i) / steps)
		path.append(Vector3(side * (13.4 + cos(a) * 9.4), 33.2 + sin(a) * 6.4, 0))
	for i in path.size() - 1:
		var way := path[i + 1] - path[i]
		# A little longer than the step, so that the bends stay closed.
		m.cylinder(path[i] + way * 0.5, Vector3(1.6, 1.6, way.length() + 1.0), LIGHT_GOLD, sides,
			Basis(Quaternion(Vector3.UP, way.normalized())))


# A white star on the cup's front.
static func _star(m: Models.Mesher) -> void:
	var middle := Vector3(0, 33.2, 16.4)
	for i in 10:
		var a := Vector2.from_angle(PI / 2.0 + TAU * i / 10.0) * (5.4 if i % 2 == 0 else 2.6)
		var b := Vector2.from_angle(PI / 2.0 + TAU * (i + 1) / 10.0) * (2.6 if i % 2 == 0 else 5.4)
		m.flat(middle + Vector3(0, 0, 0.6), middle + Vector3(a.x, a.y, 0), middle + Vector3(b.x, b.y, 0), Kit.WHITE,
			Vector3.BACK)


## The car in pieces, then the car: none when it is made.
func car_steps(look: PlayerLook) -> Array[Step]:
	if _cars_built.has("%s %s" % [look.paint_key(), look.hat]):
		return []
	return [Step.new("car body", _body.bind(look)), Step.new("car driver", _driver.bind(look)),
		Step.new("car", car.bind(look))]


## The player's car with their toy at the wheel, made once. The full cup and the small car use it.
func car(look: PlayerLook) -> ArrayMesh:
	var key := "%s %s" % [look.paint_key(), look.hat]
	if not _cars_built.has(key):
		_keep(_cars_built, key, _build_car(look))
	return _cars_built.take(key)


# The body of the vehicle of the look's animal, with its wheels.
func _body(look: PlayerLook) -> ArrayMesh:
	var key := "body %s" % look.paint_key()
	if not _parts.has(key):
		var body := VehiclePen.new()
		body.painted_light = true
		Vehicles.draw(body, look.animal, look.ink())
		var meshes: Array[Mesh] = [body.mesh(_kit.material)]
		var places: Array[Transform3D] = [Transform3D.IDENTITY]
		var wheel := _cars.wheel_mesh()
		for at in VehicleTable.of(look.animal).wheels:
			meshes.append(wheel)
			places.append(at)
		_keep(_parts, key, TownMesh.joined(meshes, places, _kit.material))
	return _parts.take(key)


func _driver(look: PlayerLook) -> ArrayMesh:
	var key := "driver %s %s" % [look.paint_key(), look.hat]
	if not _parts.has(key):
		_keep(_parts, key, _at_the_wheel(look))
	return _parts.take(key)


# As Rally's driver sits, without arms.
func _at_the_wheel(look: PlayerLook) -> ArrayMesh:
	var m := Inked.new()
	SpeedCars.add_torso(m, look.ink())
	if look.face == "angel":
		m.take(DollHead.wings(Heads.of(look.animal).wings_back_driving, 0.0, DollHead.CAR_WING_LIFT))
	DollHead.add(m, look, Moment.Face.CALM, Transform3D(Basis.IDENTITY, SpeedCars.HEAD_AT))
	return m.mesh(_kit.material)


func _build_car(look: PlayerLook) -> ArrayMesh:
	var face := Basis(Vector3.UP, PI).scaled_local(Vector3.ONE * SpeedCars.DRIVER_SCALE)
	return TownMesh.joined([_body(look), _driver(look)],
		[Transform3D.IDENTITY, Transform3D(face, VehicleTable.of(look.animal).driver_at)], _kit.material)
