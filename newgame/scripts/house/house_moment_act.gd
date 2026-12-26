## One house's part in the moment after a game: its new floors, its roof, its toy and its "+N" signs. Where each part
## stood is taken when this is made; a part that is gone since (a player who left, a toy built anew) is let be.
extends RefCounted

const HouseTown := preload("res://scripts/house/house_town.gd")
const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const Moment := preload("res://scripts/house/house_moment.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Style := preload("res://scripts/style.gd")

## A floor comes from this share of the way to the camera, so it is larger by a third and settles back, and from
## DROP_SHARE of its own height above its place.
const NEAR_SHARE := 0.25
const DROP_SHARE := 0.6
## The winner's hops while close: how high, and how many.
const HOP_HIGH := 0.6
const HOPS := 3
## The shares of the cheer in which the arms go up, and come down again at its end.
const ARMS_SHARE := 0.15
## The "+N": gold with an ink edge, this many px on a picture SCREEN_HIGH_PX high (players are as young as 6), and the
## edge's share of the text's size. Between wide houses there is room for large ones; between narrow ones (more than
## Sizes.WIDE_MOST houses) a larger one reaches into the next house.
const PLUS_WIDE_PX := 64
const PLUS_WIDE_EDGE_SHARE := 0.28
const PLUS_NARROW_PX := 54
const PLUS_NARROW_EDGE_SHARE := 0.16
const SCREEN_HIGH_PX := 1080.0
const GOLD := Color("#ffc41f")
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
var _roof: Node3D
var _roof_at := Vector3.ZERO
var _toy_at := Vector3.ZERO
var _arms: Array[Node3D] = []
var _arms_at: Array[Transform3D] = []
var _built_up := false
var _plus: Array[Label] = []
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
	var floors := Entry.floors(lot.entries)
	var count := times.floors_of(index)
	var names: Array[String] = ["Under", "Newest"]
	for k in count:
		var node := _house.get_node(names[2 - count + k]) as MeshInstance3D
		var each := floors[floors.size() - count + k]
		_floors.append(node)
		_rest.append(node.position)
		_highs.append(Sizes.PART * each.parts())
		_rise += _highs[k]
		_stars.append(each.stars)
		_plus.append(_sign(town, "Plus%d_%d" % [index, k], each.stars, signs))
	_roof = _house.get_node("Roof") as Node3D
	_roof_at = _roof.position
	_toy_at = _toy.position
	_built_up = lot.cheers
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


## The cheering toy as it covers the picture at any time of the cheer, `hops` being the heights to look at: each of
## its meshes as `seen` answers for it. The toy stands as before after it. Ask before the first pose().
func cheer_px(hops: Array[float], seen: Callable) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not _index in _times.cheering() or not is_instance_valid(_toy):
		return out
	var parts := _toy.find_children("*", "MeshInstance3D", true, false)
	for hop in hops:
		_toy.position = _toy_at + Vector3(0, hop, 0)
		for raised in REACH:
			for side in _arms.size():
				_arms[side].transform = Toy.arm_at(side, raised, _built_up)
			for part: MeshInstance3D in parts:
				out.append(seen.call(part))
	_toy.position = _toy_at
	for side in _arms.size():
		_arms[side].transform = _arms_at[side]
	return out


func drop() -> void:
	for label in _plus:
		if is_instance_valid(label):
			label.free()
	_plus.clear()


func _pose_floor(k: int, time_s: float, eye: Vector3) -> void:
	var node := _floors[k]
	var come := _times.arrived(_index, k, time_s)
	node.visible = come > 0.0
	var middle := _house.global_position + _rest[k] + Vector3(0, _highs[k] * 0.5, 0)
	var off := (eye - middle) * NEAR_SHARE + Vector3(0, _highs[k] * DROP_SHARE, 0)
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


# Down from the start, so that nobody sees who won before the floors have come; up for the cheer, and at the end as
# they were built.
func _pose_arms(time_s: float) -> void:
	var cheer := _times.cheer(time_s)
	var up := Moment.eased(cheer, 0.0, ARMS_SHARE) - Moment.eased(cheer, 1.0 - ARMS_SHARE, ARMS_SHARE)
	var back := Moment.eased(time_s, Moment.BACK_AT_S, Moment.BACK_S)
	for side in _arms.size():
		if back >= 1.0:
			_arms[side].transform = _arms_at[side]
		else:
			var rest := back if _built_up else 0.0
			_arms[side].transform = Toy.arm_at(side, lerpf(rest, 1.0, up), _built_up)


# Placed by place_signs(); its text is written once.
func _sign(town: HouseTown, name: String, stars: int, signs: Node) -> Label:
	var s := town.get_viewport().get_visible_rect().size.y / SCREEN_HIGH_PX
	var wide := _house.writing_size().x >= HouseMesh.writing_size(Sizes.WIDE_MOST).x
	var px := (PLUS_WIDE_PX if wide else PLUS_NARROW_PX) * s
	var edge := PLUS_WIDE_EDGE_SHARE if wide else PLUS_NARROW_EDGE_SHARE
	var out := Style.label("+%d" % stars, Style.number_font(), ceili(px))
	out.name = name
	out.add_theme_color_override("font_color", GOLD)
	out.add_theme_color_override("font_outline_color", Style.INK)
	out.add_theme_constant_override("outline_size", ceili(px * edge))
	out.visible = false
	signs.add_child(out)
	out.size = out.get_minimum_size()
	return out


## Puts each "+N" just right of its floor's front as `camera` sees it now, on none of its stars and prizes.
func place_signs(camera: Camera3D, time_s: float) -> void:
	if not is_instance_valid(_house) or not _house.is_inside_tree():
		for label in _plus:
			label.visible = false
		return
	for k in _plus.size():
		var shown := _times.plus_shown(_index, k, time_s)
		# From the floor's right pillar into the gap beside it: with 8 houses the gap alone is too narrow.
		var foot := _house.global_position + _rest[k] \
			+ Vector3(_floors[k].mesh.get_aabb().end.x - HouseMesh.PILLAR, 0, Sizes.DEEP * 0.5)
		var low := camera.unproject_position(foot)
		var high := camera.unproject_position(foot + Vector3(0, _highs[k], 0))
		_plus[k].visible = shown > 0.0
		_plus[k].modulate.a = shown
		# Right of the other new floor too: of two, one's sign may reach down or up to the other.
		var right := maxf(low.x, high.x)
		for other in _floors.size():
			var bottom := foot + _rest[other] - _rest[k]
			right = maxf(right, camera.unproject_position(bottom).x)
			right = maxf(right, camera.unproject_position(bottom + Vector3(0, _highs[other], 0)).x)
		_plus[k].position = Vector2(ceilf(right), roundf((low.y + high.y - _plus[k].size.y) * 0.5))
