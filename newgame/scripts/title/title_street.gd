## The title's street: the scenery, four trophy towers with their floors and prizes, and the crown with its rays in the
## sky. It builds in small steps and is posed from the title's acts and clock.
extends Node3D

const Kit := preload("res://scripts/speed_kit.gd")
const Models := preload("res://scripts/models.gd")
const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseSky := preload("res://scripts/house/house_sky.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const Step := preload("res://scripts/town/town_step.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const TitleActs := preload("res://scripts/title/title_acts.gd")
const Scenery := preload("res://scripts/title/title_scenery.gd")

## Between the middles of two towers.
const APART := 8.0
## How far in front of its tower's middle a toy stands on the roof.
const TOY_Z := 0.4
## The new floor settles with a small bounce.
const BOUNCE_S := 0.3
const BOUNCE_HIGH := 0.22
## The crown's light: rays around its middle.
const RAYS := 12
const RAY_LONG := 7.5
const RAY_DEEP := -3.5
const CLOUD_DRIFT := 2.5
const CLOUD_DRIFT_PER_S := 0.07

var _kit := Kit.new()
var _winner := 0
var _floors: Array[Array] = []
## Worked out from the floors once: each roof's top, and how high the winner's new floor is.
var _tops: Array[float] = []
var _new_floor_high := 0.0
var _looks: Array[PlayerLook] = []
var _houses: Array[House] = []
var _crown: Node3D
var _crown_middle := Vector3.ZERO
var _crown_size := 0.2
var _crown_yaw := 0.0


## Set before steps(): who wins, each tower's floors and its look, from left to right.
func configure(winner: int, floors: Array[Array], looks: Array[PlayerLook]) -> void:
	_winner = winner
	_floors = floors
	_looks = looks
	_tops.clear()
	for i in floors.size():
		_tops.append(Sizes.height(floors_of(i)))
	_new_floor_high = Sizes.PART * floors_of(winner)[-1].parts()


static func tower_x(i: int) -> float:
	return (i - (TitleActs.TOWERS - 1) / 2.0) * APART


func steps() -> Array[Step]:
	var places := PackedFloat32Array()
	for i in TitleActs.TOWERS:
		places.append(tower_x(i))
	var out := Scenery.steps(self, _kit, places)
	for i in TitleActs.TOWERS:
		var house := House.new()
		house.name = "Tower%d" % i
		house.position = Vector3(tower_x(i), 0, 0)
		add_child(house)
		_houses.append(house)
		out.append_array(house.steps(floors_of(i), _looks[i], TitleActs.TOWERS, i == _winner))
	out.append(Step.new("crown", _build_crown, true))
	return out


func floors_of(i: int) -> Array[HouseFloor]:
	var out: Array[HouseFloor] = []
	out.assign(_floors[i])
	return out


## The height of a tower's roof top once every floor is in.
func top_of(i: int) -> float:
	return _tops[i]


## Where the toy of a tower stands now: on the roof, which the new floor lifts.
func toy_spot(i: int) -> Vector3:
	var high := top_of(i)
	if i == _winner and not _houses.is_empty():
		var roof := _houses[i].get_node("Roof") as Node3D
		high = roof.position.y + Sizes.ROOF_HIGH
	return Vector3(tower_x(i), high, TOY_Z)


## The middle of the front of the winner's new floor, and its height.
func new_floor() -> Vector3:
	return Vector3(tower_x(_winner), top_of(_winner) - Sizes.ROOF_HIGH - _new_floor_high * 0.5, 1.2)


func new_floor_high() -> float:
	return _new_floor_high


## Puts the winner's new floor where `acts` says it is, and the clouds and the crown where the clock does.
func pose(acts: TitleActs, time_s: float, since_landing: float) -> void:
	_pose_floor(acts, since_landing)
	(get_node("Clouds") as Node3D).position.x = sin(time_s * CLOUD_DRIFT_PER_S) * CLOUD_DRIFT
	var turn := Basis(Vector3.UP, _crown_yaw + sin(time_s * 1.1) * 0.3) * Basis(Vector3.RIGHT, 0.16)
	var lift := (Crown.FOOT + Crown.TIP) * 0.5 * HouseSky.CROWN_SCALE * _crown_size
	var bob := sin(time_s * 2.0) * 0.12 * _crown_size
	_crown.transform = Transform3D(turn.scaled(Vector3.ONE * _crown_size), _crown_middle - Vector3(0, lift - bob, 0))
	(_crown.get_node("Light") as Node3D).rotation.z = time_s * 0.12


## While another page is in front, the prizes' paint stands.
func rest(on: bool) -> void:
	for house in _houses:
		house.set_process(not on)


## Hangs the crown with its middle here, `wide` units across, turned to the camera.
func place_crown(middle: Vector3, wide: float, yaw: float) -> void:
	_crown_middle = middle
	_crown_size = wide / (Crown.RIM_RADIUS * 2.0 * HouseSky.CROWN_SCALE)
	_crown_yaw = yaw


func _pose_floor(acts: TitleActs, since_landing: float) -> void:
	var house := _houses[_winner]
	var high := new_floor_high()
	var top := top_of(_winner) - Sizes.ROOF_HIGH
	var foot := top - high
	var bounce := 0.0
	if since_landing > 0.0 and since_landing < BOUNCE_S:
		bounce = sin(since_landing / BOUNCE_S * PI) * BOUNCE_HIGH
	var newest := house.get_node("Newest") as Node3D
	newest.visible = acts.landed
	newest.position.y = foot
	(house.get_node("Roof") as Node3D).position.y = lerpf(foot, top, acts.rise) + bounce


func _build_crown() -> void:
	_crown = Node3D.new()
	_crown.name = "Crown"
	add_child(_crown)
	var crown := Crown.put_on(_crown, _kit.material)
	crown.position = Vector3.ZERO
	crown.scale = Vector3.ONE * HouseSky.CROWN_SCALE
	crown.visible = true
	var light := _kit.instance(_rays(), "Light", false, _crown)
	light.position = Vector3(0, (Crown.FOOT + Crown.TIP) * 0.5 * HouseSky.CROWN_SCALE, RAY_DEEP)


# A glow that fades to nothing at its rim, with every other wedge longer: the rays.
func _rays() -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var wedges := RAYS * 2
	for i in wedges:
		var reach := RAY_LONG * (1.0 if i % 2 == 0 else 0.55)
		var from := Vector3(cos(TAU * i / wedges), sin(TAU * i / wedges), 0)
		var to := Vector3(cos(TAU * (i + 1) / wedges), sin(TAU * (i + 1) / wedges), 0)
		points.append_array(PackedVector3Array([Vector3.ZERO, to * reach, from * reach]))
		normals.append_array(PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]))
		var clear := Color(HouseSky.LIGHT, 0.0)
		colors.append_array(PackedColorArray([HouseSky.LIGHT, clear, clear]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, HouseSky.unshaded(_kit, true))
	return out
