## The race's cars with their drivers, wheels, wind-up keys and ground shadows, placed from the rules' cars. The
## meshes are the speed scene's.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const CarWheel := preload("res://scripts/car_wheel.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Pose := preload("res://scripts/race/race_pose.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Ramps := preload("res://scripts/race/race_ramps.gd")
const RampEase := preload("res://scripts/race/race_ramp_ease.gd")
const Reach := preload("res://scripts/race/race_ramp_reach.gd")
const NoseEase := preload("res://scripts/race/race_nose_ease.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const Grounds := preload("res://scripts/race/race_grounds.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Limits := preload("res://scripts/limits.gd")
const Table := preload("res://scripts/vehicles/vehicle_table.gd")
const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const EffectMeshes := preload("res://scripts/race/race_effect_meshes.gd")

## Both screens draw the cars this much under the size they were made for: a tenth smaller, so that they have room.
const SMALLER := 0.9
## How far a jump rises above the straight line from the lip to the ground, in units (the speed scene's).
const JUMP_RISE := 2.2
## Nose up at takeoff and down at landing.
const JUMP_PITCH_RAD := 0.3
## Smaller than in the speed scene, which looks from far off: from close behind, a big head hides the road ahead.
const DRIVER_SCALE := 0.95
## The pointer over the player's car: the crown of their driver's head, and how far over it the pointer's middle is.
## Its point hangs 0.16 over the crown: higher up it looks like a thing on the road ahead. The crown is this high at
## least; long ears or a hat that reach higher where the pointer hangs raise it (crown_of()).
const MARKER_CROWN := Vector3(0, 3.14, CarParts.DRIVER_AT.z)
const CROWN_META := "crown"
## How far from the head's upright middle something counts as under the pointer, in car units: a bunny's ears do, a
## bear's do not. And how much of it, an ink line's worth, may reach up without moving the pointer.
const CROWN_REACH := 0.47
const CROWN_SLACK := 0.1
const MARKER_OVER := 0.485
const SHADOW_HEIGHT := 0.11
const KEY_AT := Table.KEY_AT
const KEY_TURN_RAD_PER_S := 4.0
## The colors of a race for one with no look picked: the player is blue, the computer cars take the next ones. The
## places card of that race reads it too, so a car has one color everywhere.
const COLOR_OF_CAR: Dictionary[String, int] = {RaceSession.PLAYER_ID: 0, "cpu1": 1, "cpu2": 2, "cpu3": 3}

var bodies: Dictionary[String, Node3D] = {}
## Empty when grounds draw what lies under the cars.
var shadows: Dictionary[String, Node3D] = {}
var wheels: MultiMeshInstance3D

var _grounds: Grounds
var _keys: MultiMeshInstance3D
## Each car's place in the grid's order.
var _index: Dictionary[String, int] = {}
## In that order: what each car is, and where its wheels start among all the cars' wheels, with one more for the end.
var _vehicles: Array[Vehicle] = []
var _first_wheel := PackedInt32Array()
## The wheels' and keys' buffers as rows of four numbers, three rows a place: kept and written over each picture.
var _wheel_rows := PackedVector4Array()
var _key_rows := PackedVector4Array()
var _marker: MeshInstance3D
var _marker_crown := MARKER_CROWN
var _scale: float
var _eases: Dictionary[String, RampEase] = {}
var _noses: Dictionary[String, NoseEase] = {}
## How far the nose of the car being placed points into its corner.
var _nose_rad := 0.0
var _looks: Array[CarLook]
## Half the longest wheel base of the race's cars at the size in use, and where such a car can be on a ramp.
var _longest_half := 0.0
var _reach: Reach
## The race's time of the picture being placed.
var _time_s := 0.0


## car_scale is the car size picture setting: 1 is the model as drawn. With no looks named, the cars are those of
## the race for one. With grounds named, they draw what lies under the cars; else each car has a shadow of its own.
func _init(kit: Kit, car_scale: float, parent: Node, looks: Array[CarLook] = [], grounds: Grounds = null) -> void:
	_grounds = grounds
	_scale = car_scale
	_looks = looks if not looks.is_empty() else grid_looks()
	var drivers := DriverMesh.new(kit, [] as Array[CarLook])
	_first_wheel.append(0)
	for look in _looks:
		_vehicles.append(Table.of(look.animal))
		_first_wheel.append(_first_wheel[-1] + _vehicles[-1].wheels.size())
	var blank: Array[Transform3D] = []
	blank.resize(maxi(_first_wheel[-1], _looks.size()))
	blank.fill(Transform3D.IDENTITY)
	wheels = kit.multi(wheel_mesh(), "Wheels", blank.slice(0, _first_wheel[-1]), false, parent)
	_keys = kit.multi(key_mesh(), "Keys", blank.slice(0, _looks.size()), false, parent)
	_wheel_rows.resize(_first_wheel[-1] * 3)
	_key_rows.resize(_looks.size() * 3)
	for look in _looks:
		var vehicle := _vehicles[_index.size()]
		_index[look.id] = _index.size()
		var body := kit.instance(Meshes.body_mesh(look.animal, look.ink()), look.id, false, parent)
		var driver := kit.instance(drivers.mesh_in(look, DriverState.Kind.PLAIN), "Driver", false, body)
		# Seen from behind, the driver looks where the car goes.
		driver.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * DRIVER_SCALE), CarParts.DRIVER_AT)
		bodies[look.id] = body
		body.set_meta(Vehicle.META, vehicle)
		if look.marked:
			body.set_meta(CROWN_META, Vector3(0, _crown_high(driver.mesh), MARKER_CROWN.z))
		_eases[look.id] = RampEase.new()
		_noses[look.id] = NoseEase.new()
		if _grounds == null:
			shadows[look.id] = kit.instance(Grounds.shade_mesh(), look.id + "Shadow", false, parent)
		if look.marked:
			_mark(kit, body)


## Every car's wheel and wind-up key: kept (race_kept_meshes.gd), as the bodies are (vehicle_meshes.gd).
static func wheel_mesh() -> ArrayMesh:
	return Kept.mesh(&"wheel", func() -> ArrayMesh: return CarWheel.mesh(Kept.kit().material))


static func key_mesh() -> ArrayMesh:
	return Kept.mesh(&"car_key", func() -> ArrayMesh: return SpeedCars.new(Kept.kit()).key_mesh())


## The race for one: the player's car, `player_id` in the rules, is pointed at. With no players named, the player is
## blue.
static func grid_looks(player_id := RaceSession.PLAYER_ID, players: Array[RacePlayer] = []) -> Array[CarLook]:
	var ids: Array[String] = []
	for id: String in RaceSession.GRID:
		ids.append(player_id if id == RaceSession.PLAYER_ID else id)
	var racing := players
	if racing.is_empty():
		racing = [RacePlayer.new(player_id, COLOR_OF_CAR[RaceSession.PLAYER_ID])]
	return looks_for(ids, racing, player_id)


## Each car's color and hat, in the order of `ids`: a player's own, and for the computer cars, in turn, the first
## colors no player has, each as that color's animal with no hat. So no two cars have one color.
static func looks_for(ids: Array[String], players: Array[RacePlayer], marked_id := "") -> Array[CarLook]:
	var own: Dictionary[String, RacePlayer] = {}
	for player in players:
		own[player.id] = player
	var free: Array[int] = []
	for color in Limits.PLAYER_COLORS:
		if not players.any(func(player: RacePlayer) -> bool: return player.color == color):
			free.append(color)
	var out: Array[CarLook] = []
	for id in ids:
		if own.has(id):
			out.append(CarLook.of(id, own[id].look(), id == marked_id))
		else:
			var color: int = free.pop_front()
			out.append(CarLook.of(id, PlayerLook.of_color(color), id == marked_id))
	return out


## The same for all cars of a race, in the grid's order.
static func looks_in(session: RaceSession) -> Array[CarLook]:
	return looks_for(session.car_ids(), session.players)


## Each car's color and hat, in the order they were built.
func car_looks() -> Array[CarLook]:
	return _looks


## A new car size, from the next place() on.
func resize(car_scale: float) -> void:
	_scale = car_scale


## Works out every car between the ends of the race's last step, by the time not used yet. write() draws them.
func place(session: RaceSession) -> void:
	var share := session.draw_share()
	_time_s = session.blend.time_s(session.sim, share)
	var longest := 0.0
	for vehicle in _vehicles:
		longest = maxf(longest, (vehicle.front_units + vehicle.back_units) / 2.0)
	_longest_half = longest * _scale
	if _reach == null or not _reach.covers(session.sim.track, _longest_half):
		_reach = Reach.new(session.sim.track, _longest_half)
	for i in _looks.size():
		var id := _looks[i].id
		var to := session.blend.to_of(id, session.sim)
		_place_car(i, session.sim.track, session.blend.from_of(id, to), to, share)


## Moves one car's whole picture along the ground, until the next place(). The rules' car stays where it is.
func shift(id: String, by: Vector3) -> void:
	var i := _index[id]
	bodies[id].position += by
	if _grounds != null:
		_grounds.shift(i, by)
	else:
		shadows[id].position += by
	for w in range(_first_wheel[i], _first_wheel[i + 1]):
		_shift_rows(_wheel_rows, w, by)
	_shift_rows(_key_rows, i, by)


## Hands what place() and shift() have worked out to the renderer, once a picture: each draw's whole buffer.
func write() -> void:
	wheels.multimesh.buffer = _wheel_rows.to_byte_array().to_float32_array()
	_keys.multimesh.buffer = _key_rows.to_byte_array().to_float32_array()
	if _grounds != null:
		_grounds.write()


# `rolled` is how far the car has driven, in units. Each wheel turns by its own radius; most of a car's wheels are
# alike, and are worked out once. A third axle hangs `sag` car units lower than the body holds it.
func _store_wheels(i: int, body: Transform3D, rolled: float, sag: float) -> void:
	var sized := Basis.IDENTITY
	var x := Vector4.ZERO
	var y := Vector4.ZERO
	var z := Vector4.ZERO
	var from := _first_wheel[i] * 3
	var places := _vehicles[i].wheels
	for w in places.size():
		var wheel := places[w]
		if w == 0 or wheel.basis != sized:
			sized = wheel.basis
			var radius := CarParts.WHEEL_RADIUS * sized.get_scale().y
			var spin := Basis(Vector3.RIGHT, -fposmod(rolled / radius, TAU))
			var turned := (body.basis * sized * spin).transposed()
			x = Vector4(turned.x.x, turned.x.y, turned.x.z, 0.0)
			y = Vector4(turned.y.x, turned.y.y, turned.y.z, 0.0)
			z = Vector4(turned.z.x, turned.z.y, turned.z.z, 0.0)
		var held := wheel.origin
		if held.z == _vehicles[i].middle_z:
			held.y -= sag
		var origin := body * held
		x.w = origin.x
		y.w = origin.y
		z.w = origin.z
		_wheel_rows[from] = x
		_wheel_rows[from + 1] = y
		_wheel_rows[from + 2] = z
		from += 3


# A place's three rows in a buffer: each axis' share of one world direction, and the origin's.
static func _store(rows: PackedVector4Array, index: int, at: Transform3D) -> void:
	var turned := at.basis.transposed()
	var origin := at.origin
	rows[index * 3] = Vector4(turned.x.x, turned.x.y, turned.x.z, origin.x)
	rows[index * 3 + 1] = Vector4(turned.y.x, turned.y.y, turned.y.z, origin.y)
	rows[index * 3 + 2] = Vector4(turned.z.x, turned.z.y, turned.z.z, origin.z)


static func _shift_rows(rows: PackedVector4Array, index: int, by: Vector3) -> void:
	for row in 3:
		rows[index * 3 + row].w += by[row]


# A pointer over the player's car.
func _mark(kit: Kit, body: Node3D) -> void:
	var m := Models.Mesher.new()
	m.cylinder(Vector3.ZERO, Vector3(0.0, 0.38, 0.65), EffectMeshes.GOLD, 8)
	m.cylinder(Vector3(0, 0.355, 0), Vector3(0.38, 0.38, 0.06), Kit.WHITE, 8)
	_marker = kit.instance(m.mesh(kit.material), "Marker", false, body)
	_marker_crown = crown_of(body)
	_stand_marker(0.0)


static func _crown_high(driver: Mesh) -> float:
	var points: PackedVector3Array = driver.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var top := 0.0
	for p in points:
		if Vector2(p.x, p.z).length() * DRIVER_SCALE < CROWN_REACH:
			top = maxf(top, p.y)
	return maxf(MARKER_CROWN.y, CarParts.DRIVER_AT.y + top * DRIVER_SCALE - CROWN_SLACK)


## The crown of this car's driver, in the car's space.
static func crown_of(car: Node3D) -> Vector3:
	return car.get_meta(CROWN_META, MARKER_CROWN)


# Upright over the head however far the car's nose is up: tipped back, it shows only its cap and looks like a hat.
func _stand_marker(pitch: float) -> void:
	var upright := Basis(Vector3.RIGHT, -pitch)
	_marker.transform = Transform3D(upright, _marker_crown + upright * Vector3(0, MARKER_OVER, 0))


func _place_car(i: int, track: RallyTrack, from: Pose, to: Pose, share: float) -> void:
	var id := _looks[i].id
	_nose_rad = _noses[id].offset(lerpf(from.nose, to.nose, share), _time_s, lerp_angle(from.heading, to.heading, share))
	var yaw := _yaw(from, to, share)
	var flat := Basis.looking_at(Map.heading(yaw))
	var at := from.at.lerp(to.at, share)
	var jumping := from.airborne or to.airborne
	var vehicle := _vehicles[i]
	var ride := _ride_over(id, track, from, to, share) if jumping else _ride_on(id, track, at, yaw, vehicle)
	var turned := flat * Basis(Vector3.RIGHT, ride.y)
	var where := Map.to_world(track, at.x, at.y, ride.x)
	var body := bodies[id]
	body.transform = Transform3D(turned.scaled_local(Vector3.ONE * _scale), where)
	if _looks[i].marked:
		_stand_marker(ride.y)
	# The shadow lies on what is under the car: the ramp's slope, or in a jump the ground, smaller the higher it flies.
	# Off a jump it is turned as the body is and keeps its size.
	var under := flat * Basis(Vector3.RIGHT, ride.w) if jumping else turned
	var shrink := lerpf(_shrink(from), _shrink(to), share) if jumping else 1.0
	where.y = ride.z + SHADOW_HEIGHT
	var ground := Transform3D(under.scaled_local(Vector3.ONE * _scale * shrink), where)
	if _grounds != null:
		_grounds.place(i, ground)
	else:
		shadows[id].transform = ground
	var whole := body.transform
	var sag := 0.0
	if not jumping and ride.x > 0.0 and not is_nan(vehicle.middle_z):
		sag = _sag(track, at, yaw, ride, vehicle)
	_store_wheels(i, whole, lerpf(from.distance, to.distance, share) * Map.UNITS_PER_TILE, sag)
	var wind := Basis(Vector3.BACK, fposmod(_time_s * KEY_TURN_RAD_PER_S + i, TAU))
	_store(_key_rows, i, whole * Transform3D(wind, vehicle.key_at))


func _yaw(from: Pose, to: Pose, share: float) -> float:
	return lerp_angle(from.heading, to.heading, share) + _nose_rad


# How the car stands, as (height, pitch, shadow's height, shadow's pitch). On the ground at both ends it stands on the
# slope under where it is drawn.
func _ride_on(id: String, track: RallyTrack, at: Vector2, yaw: float, vehicle: Vehicle) -> Vector4:
	var stance := _stance(track, at, yaw, vehicle)
	var height := _eases[id].height(stance.x, at, _time_s)
	# The nose comes up with the car.
	var pitch := stance.y * (height / stance.x if stance.x > 0.0 else 1.0)
	return Vector4(height, pitch, height, pitch)


# The same four with an end of the step in the air: between the two ends.
func _ride_over(id: String, track: RallyTrack, from: Pose, to: Pose, share: float) -> Vector4:
	# A car in the air is on no slope: the ramp's easing starts over when it is down.
	_eases[id].forget()
	var vehicle := _vehicles[_index[id]]
	return _end_of(track, from, vehicle).lerp(_end_of(track, to, vehicle), share)


# The same four for one end of a step that has a jump in it.
func _end_of(track: RallyTrack, pose: Pose, vehicle: Vehicle) -> Vector4:
	if pose.airborne:
		var t := pose.jump_progress
		var height := _air_height(t)
		# Low over the road the car levels out, so that no wheel of either axle reaches into it.
		var nose_down := asin(minf(height / (vehicle.front_units * _scale), 1.0))
		var nose_up := asin(minf(height / (vehicle.back_units * _scale), 1.0))
		return Vector4(height, clampf(JUMP_PITCH_RAD * (1.0 - 2.0 * t), -nose_down, nose_up), 0.0, 0.0)
	var stance := _stance(track, pose.at, pose.heading + _nose_rad, vehicle)
	return Vector4(stance.x, stance.y, stance.x, stance.y)


# The height of the car's place and its pitch. The slope is read under both axles, whose middle need not be the car's
# place.
func _stance(track: RallyTrack, at: Vector2, yaw: float, vehicle: Vehicle) -> Vector2:
	var half := (vehicle.front_units + vehicle.back_units) / 2.0 * _scale
	var ahead := (vehicle.front_units - vehicle.back_units) / 2.0 * _scale
	var middle := at
	if ahead != 0.0:
		middle += Vector2.from_angle(yaw) * (ahead / Map.UNITS_PER_TILE)
	var out := Ramps.stance(track, middle, yaw, half, _reach)
	return Vector2(out.x - ahead * tan(out.y), out.y)


# At the foot of a ramp a straight car holds a third, middle axle off the road: how far, in car units.
func _sag(track: RallyTrack, at: Vector2, yaw: float, ride: Vector4, vehicle: Vehicle) -> float:
	var back := vehicle.middle_z * _scale
	var spot := at - Vector2.from_angle(yaw) * (back / Map.UNITS_PER_TILE)
	var ground := Ramps.stance(track, spot, yaw, 0.0, _reach).x
	return maxf(0.0, ride.x - back * tan(ride.y) - ground) / _scale


static func _air_height(t: float) -> float:
	return Ramps.HEIGHT * (1.0 - t) + 4.0 * JUMP_RISE * t * (1.0 - t)


static func _shrink(pose: Pose) -> float:
	return clampf(1.0 - _air_height(pose.jump_progress) * 0.1, 0.5, 1.0) if pose.airborne else 1.0
