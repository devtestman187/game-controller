## One house's part in the moment after a game: its new floors, its roof, its toy and its "+N" signs
## (house_moment_plus.gd). Where each part stood is taken when this is made; a part that is gone since (a player who
## left, a toy built anew) is let be.
extends RefCounted

const HouseTown := preload("res://scripts/house/house_town.gd")
const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const Moment := preload("res://scripts/house/house_moment.gd")
const Plus := preload("res://scripts/house/house_moment_plus.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

## A floor comes from this share of the way to the camera, so it is larger by a third and settles back, and from
## DROP_SHARE of its own height above its place.
const NEAR_SHARE := 0.25
const DROP_SHARE := 0.6
## The winner's hops while close: how high, and how many.
const HOP_HIGH := 0.6
const HOPS := 3
## The shares of the cheer in which the arms go up, and come down again at its end.
const ARMS_SHARE := 0.15
## The shares of the arms' way at which a cheering toy covers the most: down, level and up.
const REACH: Array[float] = [0.0, 0.5, 1.0]

var _index := 0
var _times: Moment
var _house: House
var _toy: Node3D
## The new floors' nodes, the lower first, where each stood and how high each is.
var _floors: Array[MeshInstance3D] = []
var _rest: Array[Vector3] = []
var _highs: Array[float] = []
var _rise := 0.0
## How far over its place the floor starts: by a plain floor's height, also for the tall one, which would else fly
## into the words over the picture.
var _drop := 0.0
var _roof: Node3D
var _roof_at := Vector3.ZERO
var _toy_at := Vector3.ZERO
var _arms: Array[Node3D] = []
var _arms_at: Array[Transform3D] = []
var _built_up := false
## A toy built laughing: its body, the laughing mesh it was built with and the calm one; no body where it was not.
var _body: MeshInstance3D
var _laughing: Mesh
var _calm: Mesh
var _plus: Plus
var _town: HouseTown
## The stars of each new floor, and the player's count with all of them.
var _stars: Array[int] = []
var _points := 0


## `lot` is the house's as after the game; `signs` takes the "+N" labels.
func _init(town: HouseTown, index: int, lot: ViewLot, times: Moment, signs: Node) -> void:
	_index = index
	_times = times
	_town = town
	_points = lot.points
	_house = town.house_of(index)
	_toy = town.toy_of(index)
	_plus = Plus.new(index, _house, times)
	var floors := Entry.floors(lot.entries)
	var count := times.floors_of(index)
	for k in count:
		var node := _house.get_node("Newest") as MeshInstance3D
		var each := floors[-1]
		_floors.append(node)
		_rest.append(node.position)
		_highs.append(Sizes.PART * each.parts())
		_drop = _highs[k] * DROP_SHARE / each.counts()
		_rise += _highs[k]
		# What it counts: the golden floor's stars are drawn once and count twice.
		_stars.append(each.stars * each.counts())
		_plus.add(node, _highs[k], _stars[k], signs)
	_roof = _house.get_node("Roof") as Node3D
	_roof_at = _roof.position
	_toy_at = _toy.position
	_built_up = lot.cheers
	_calm = Toy.calm_body(lot.look, not lot.here)
	if _built_up and _calm != null:
		_body = _toy.get_node("Body") as MeshInstance3D
		_laughing = _body.mesh
	for name: String in ["ArmRight", "ArmLeft"]:
		var arm := _toy.get_node(name) as Node3D
		_arms.append(arm)
		_arms_at.append(arm.transform)


## `eye` is where the camera of the whole row stands: the floors come in from its side.
func pose(time_s: float, eye: Vector3) -> void:
	if not is_instance_valid(_house) or not _house.is_inside_tree():
		return
	var down := (1.0 - _times.opened(_index, time_s)) * _rise
	_roof.position = _roof_at - Vector3(0, down, 0)
	for k in _floors.size():
		_pose_floor(k, time_s, eye)
	_count(time_s)
	if is_instance_valid(_toy):
		var hop := absf(sin(_times.cheer(time_s) * PI * HOPS)) * HOP_HIGH * _times.nearness(time_s)
		_toy.position = _toy_at + Vector3(0, hop - down, 0)
		if _index in _times.cheering():
			_pose_arms(time_s)


## The cheering toy at any time of the cheer, `hops` being the heights to look at: each of its meshes is given to
## `see` as it stands then. The toy stands as before after it. Ask before the first pose().
func see_cheer(hops: Array[float], see: Callable) -> void:
	if not _index in _times.cheering() or not is_instance_valid(_toy):
		return
	var parts := _toy.find_children("*", "MeshInstance3D", true, false)
	for hop in hops:
		_toy.position = _toy_at + Vector3(0, hop, 0)
		for raised in REACH:
			for side in _arms.size():
				_arms[side].transform = Toy.arm_at(side, raised, _built_up)
			for part: MeshInstance3D in parts:
				see.call(part)
	_toy.position = _toy_at
	for side in _arms.size():
		_arms[side].transform = _arms_at[side]


## Where the "+N" signs are seen with `camera` the share `way` of its way to the winners.
func signs_px(camera: Camera3D, way: float) -> Array[Rect2]:
	var near := way if _index in _times.close_ones() else 0.0
	return _plus.px_at(camera, near)


## Places the "+N" signs close up, if this house is one the camera goes to; `camera` stands there
## (house_moment_plus.gd choose()).
func choose_close(camera: Camera3D, taken: Array[Rect2]) -> void:
	var close := _times.close_ones()
	if _index in close:
		_plus.choose(camera, taken, close.size() > 1 and _index == close[0])


## The "+N" signs as `camera` sees their floors now.
func place_signs(camera: Camera3D, time_s: float) -> void:
	if is_instance_valid(_house) and _house.is_inside_tree():
		_plus.place(camera, time_s)
	else:
		_plus.hide_all()


## The toy is left as built, also where the town could not be posed any more.
func drop() -> void:
	_wear(true)
	_plus.drop()


func _wear(laughing: bool) -> void:
	if is_instance_valid(_body):
		_body.mesh = _laughing if laughing else _calm


func _pose_floor(k: int, time_s: float, eye: Vector3) -> void:
	var node := _floors[k]
	var come := _times.arrived(_index, k, time_s)
	node.visible = come > 0.0
	var middle := _house.global_position + _rest[k] + Vector3(0, _highs[k] * 0.5, 0)
	var off := (eye - middle) * NEAR_SHARE + Vector3(0, _drop, 0)
	node.position = _rest[k] + off * (1.0 - come)


# A floor's stars are counted once it has landed. Written on every pose: the town may write its signs anew meanwhile.
func _count(time_s: float) -> void:
	var writing := _town.writing_of(_index)
	if writing == null:
		return
	var points := _points
	for k in _floors.size():
		if _times.arrived(_index, k, time_s) < 1.0:
			points -= _stars[k]
	writing.count(points)


# Arms down and the calm face from the start, so that nobody sees who won before the floors have come; up and
# laughing from the cheer on, and at the end as they were built.
func _pose_arms(time_s: float) -> void:
	var cheer := _times.cheer(time_s)
	_wear(cheer > 0.0)
	var up := Moment.eased(cheer, 0.0, ARMS_SHARE) - Moment.eased(cheer, 1.0 - ARMS_SHARE, ARMS_SHARE)
	var back := Moment.eased(time_s, Moment.BACK_AT_S, Moment.BACK_S)
	for side in _arms.size():
		if back >= 1.0:
			_arms[side].transform = _arms_at[side]
		else:
			var rest := back if _built_up else 0.0
			_arms[side].transform = Toy.arm_at(side, lerpf(rest, 1.0, up), _built_up)
