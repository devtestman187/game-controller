## One player's trophy house as a node the town can build. Settled, all of it is one mesh and one draw ("Body"). With
## the newest floor apart, so that it can fall in, there are three: the body (foundation and older floors), "Newest"
## (that floor at its foot) and "Roof" (roof and flag), so that the moment after a game can move the last two. The two
## golden floors of a double entry are both apart: "Under" is the lower one.
## Each foundation, floor and roof is made once, alone, and kept; a house is those pieces put together.
extends Node3D

const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const HouseMotion := preload("res://scripts/house/house_motion.gd")
const HousePaint := preload("res://scripts/house/house_paint.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Step := preload("res://scripts/town/town_step.gd")
const TownMesh := preload("res://scripts/town/town_mesh.gd")

## How often a piece's mesh was read back, so a test can tell which steps do it.
var reads := 0

## Pieces made so far, each with its foot at 0, filed under look, houses and what it is.
var _parts: Dictionary[String, ArrayMesh] = {}
## Each piece's arrays, read back in the step that made it: reading is the slow part of putting a house together.
var _arrays: Dictionary[String, Array] = {}
## The flag is golden: the house that won the party. Set before steps(); only the roof is made again.
var gold_flag := false
## What was asked for last, which may still be waiting for its steps.
var _wanted: Array[HouseFloor] = []
var _look := PlayerLook.new()
var _houses := 1
var _asked := 0
## What is seen, and the number of the request it came from: an older commit must not take over again.
var _shown: Array[HouseFloor] = []
var _shown_houses := 1
var _shown_key := ""
var _shown_asked := 0
var _body: MeshInstance3D
var _under: MeshInstance3D
var _newest: MeshInstance3D
var _roof: MeshInstance3D
## Set before steps(): the flag is a piece of its own, so that show_flag() can take it away.
var flag_apart := false
var _flag: MeshInstance3D
var _flag_shown := true


func _init() -> void:
	# A paused tree would leave a prize in mid air: a house goes on, and a hold brings it to rest.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_body = TownMesh.node(self, "Body", null)
	_under = TownMesh.node(self, "Under", null)
	_under.visible = false
	_newest = TownMesh.node(self, "Newest", null)
	_roof = TownMesh.node(self, "Roof", null)
	_flag = TownMesh.node(self, "Flag", null)
	_flag.visible = false


# While in the tree, a house's prizes may be the one of the street that hops, and it moves the paint's clock on.
func _enter_tree() -> void:
	HousePaint.join(_prize_ids)


func _exit_tree() -> void:
	HousePaint.leave(_prize_ids)


func _process(delta: float) -> void:
	HousePaint.tick(delta, Engine.get_process_frames())


func _prize_ids() -> PackedInt32Array:
	var out := PackedInt32Array()
	var foot := Sizes.BASE_HIGH
	for each in _shown:
		out.append(HouseMotion.prize_id(_look.color, foot))
		foot = HouseMesh.floor_top(each, foot)
	return out


## What brings the house to these floors, oldest first, piece by piece; only the last step changes what is seen.
## None if it shows just this already. `apart` keeps the newest floor and the roof as nodes of their own.
func steps(floors: Array[HouseFloor], look: PlayerLook, houses: int, apart := false) -> Array[Step]:
	_wanted = floors.duplicate()
	_look = PlayerLook.new(look.color, look.hat)
	_houses = houses
	_asked += 1
	var out: Array[Step] = []
	if _key(_wanted, _look, houses, apart) == _shown_key:
		_shown_asked = _asked
		return out
	var new_floors: Dictionary[String, HouseFloor] = {}
	var new_feet: Dictionary[String, float] = {}
	var foot := Sizes.BASE_HIGH
	for each in _wanted:
		var key := _floor_name(each, _look, houses, foot)
		if not _parts.has(key):
			new_floors[key] = each
			new_feet[key] = foot
		foot = HouseMesh.floor_top(each, foot)
	for each: HouseFloor in new_floors.values():
		out.append_array(HousePrizes.ready_steps(each, _look))
	if not _parts.has(_name(_look, houses, "base")):
		out.append(Step.new("base", _base.bind(_look, houses)))
	for key: String in new_floors:
		out.append(Step.new("fit", HousePrizes.fit_ahead.bind(new_floors[key], _look, houses, new_feet[key])))
		out.append(Step.new("floor", _floor.bind(new_floors[key], _look, houses, new_feet[key])))
	if not _parts.has(_name(_look, houses, _roof_piece())):
		out.append(Step.new("roof", _top.bind(_look, houses)))
	out.append(Step.new("commit", _commit.bind(_wanted, _look, houses, apart, _asked), true))
	return out


## All of steps() at once.
func build(floors: Array[HouseFloor], look: PlayerLook, houses: int, apart := false) -> void:
	_run(steps(floors, look, houses, apart))


## One floor more on what was asked for last: it stands apart, and the one that did joins the body. Nothing older is
## made again. build() or steps() must have come first.
func add_steps(newest: HouseFloor) -> Array[Step]:
	var floors := _wanted.duplicate()
	floors.append(newest)
	return steps(floors, _look, _houses, true)


func add(newest: HouseFloor) -> void:
	_run(add_steps(newest))


## Where the toy stands, on the roof of the house as it is seen, in the house's own space.
func toy_spot() -> Vector3:
	return HouseMesh.toy_spot(_shown)


## The middle and size of the foundation's front, where the name and the star count go.
func writing_middle() -> Vector3:
	return HouseMesh.writing_middle(_shown_houses)


func writing_size() -> Vector2:
	return HouseMesh.writing_size(_shown_houses)


func _run(all: Array[Step]) -> void:
	for step in all:
		step.run.call()


static func _name(look: PlayerLook, houses: int, what: String) -> String:
	return "%s %s %d|%s" % [look.paint_key(), look.hat, houses, what]


# The camera sees into a floor by where it stands, so its prize is fitted for that height alone.
static func _floor_name(each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> String:
	return _name(look, houses, "%s@%.3f" % [each.key(), foot])


# The roof as a piece: with the flag or without, plain or golden.
func _roof_piece() -> String:
	return "roof %s %s" % [flag_apart, gold_flag]


func _key(floors: Array[HouseFloor], look: PlayerLook, houses: int, apart: bool) -> String:
	var names := PackedStringArray()
	for each in floors:
		names.append(each.key())
	return _name(look, houses, "%s|%s|%s" % [",".join(names), apart and not floors.is_empty(), _roof_piece()])


func _base(look: PlayerLook, houses: int) -> ArrayMesh:
	var key := _name(look, houses, "base")
	if not _parts.has(key):
		var made := HouseMesh.new()
		made.add_base(look, houses)
		_keep(key, made.mesh(HousePaint.material()))
	return _parts[key]


func _floor(each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> ArrayMesh:
	var key := _floor_name(each, look, houses, foot)
	if not _parts.has(key):
		_keep(key, HousePrizes.floor_with_prize(each, look, houses, HousePaint.material(), foot))
	return _parts[key]


# The roof, with the flag unless that is a piece of its own.
func _top(look: PlayerLook, houses: int) -> ArrayMesh:
	var key := _name(look, houses, _roof_piece())
	if not _parts.has(key):
		var made := HouseMesh.new()
		made.add_roof(look, houses, 0.0, not flag_apart, gold_flag)
		_keep(key, made.mesh(HousePaint.material()))
	return _parts[key]


func _keep(key: String, piece: ArrayMesh) -> void:
	_parts[key] = piece
	reads += 1
	_arrays[key] = piece.surface_get_arrays(0)


# The flag over the highest floor, when it is a piece of its own.
func _place_flag(floors: Array[HouseFloor], look: PlayerLook, houses: int) -> void:
	if not flag_apart:
		_show(_flag, null, 0.0)
		return
	var key := _name(look, houses, "flag %s" % gold_flag)
	if not _parts.has(key):
		var made := HouseMesh.new()
		made.add_flag(look, houses, 0.0, gold_flag)
		_parts[key] = made.mesh(HousePaint.material())
	var top := Sizes.BASE_HIGH
	for each in floors:
		top = HouseMesh.floor_top(each, top)
	_show(_flag, _parts[key], top)
	show_flag(_flag_shown)


## Takes a flag that is apart off the roof, or puts it back.
func show_flag(on: bool) -> void:
	_flag_shown = on
	_flag.visible = on and _flag.mesh != null


# Puts the made pieces together and shows them, all in this one step.
func _commit(floors: Array[HouseFloor], look: PlayerLook, houses: int, apart: bool, asked: int) -> void:
	if asked < _shown_asked:
		return
	_shown_asked = asked
	var alone := _apart_count(floors) if apart else 0
	var made := HouseMesh.new()
	_base(look, houses)
	_put(made, _name(look, houses, "base"), 0.0)
	var foot := Sizes.BASE_HIGH
	for i in floors.size() - alone:
		_floor(floors[i], look, houses, foot)
		_put(made, _floor_name(floors[i], look, houses, foot), foot)
		foot = HouseMesh.floor_top(floors[i], foot)
	_show(_under, null, 0.0)
	_show(_newest, null, 0.0)
	if alone == 0:
		_top(look, houses)
		_put(made, _name(look, houses, _roof_piece()), foot)
		_show(_roof, null, 0.0)
	else:
		if alone == 2:
			_show(_under, _floor(floors[-2], look, houses, foot), foot)
			foot = HouseMesh.floor_top(floors[-2], foot)
		_show(_newest, _floor(floors[-1], look, houses, foot), foot)
		_show(_roof, _top(look, houses), HouseMesh.floor_top(floors[-1], foot))
	_show(_body, made.mesh(HousePaint.material()), 0.0)
	_place_flag(floors, look, houses)
	_shown = floors
	_shown_houses = houses
	_shown_key = _key(floors, look, houses, apart)
	_keep_standing(floors, look, houses)


# The newest floor, or both golden ones of the last game's double entry.
static func _apart_count(floors: Array[HouseFloor]) -> int:
	if floors.size() > 1 and floors[-1].golden and floors[-2].golden:
		return 2
	return mini(floors.size(), 1)


func _put(made: HouseMesh, key: String, foot: float) -> void:
	made.add_corners(_arrays[key], Transform3D(Basis.IDENTITY, Vector3(0, foot, 0)))


static func _show(node: MeshInstance3D, mesh: ArrayMesh, foot: float) -> void:
	node.mesh = mesh
	node.visible = mesh != null
	node.position = Vector3(0, foot, 0)


# Only what the house stands on is kept, else party after party would add up: the foundation, these floors at their
# heights, and the roof and flag kinds, which are few. Another color set, hat or width goes with the rest.
func _keep_standing(floors: Array[HouseFloor], look: PlayerLook, houses: int) -> void:
	var kept: Array[String] = [_name(look, houses, "base")]
	var foot := Sizes.BASE_HIGH
	for each in floors:
		kept.append(_floor_name(each, look, houses, foot))
		foot = HouseMesh.floor_top(each, foot)
	var roof := _name(look, houses, "roof ")
	var flag := _name(look, houses, "flag ")
	for key: String in _parts.keys():
		if not (kept.has(key) or key.begins_with(roof) or key.begins_with(flag)):
			_parts.erase(key)
			_arrays.erase(key)
