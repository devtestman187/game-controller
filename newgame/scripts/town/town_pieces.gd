## The town's standing pieces under one holder, as a list of small steps. Each step makes its one node the first time
## and afterwards only moves the node's pieces, so another number of lots builds nothing. Nothing casts a shadow: all
## shade is painted.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Layout := preload("res://scripts/town/town_layout.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Places := preload("res://scripts/town/town_places.gd")
const Plants := preload("res://scripts/town/town_plants.gd")
const Houses := preload("res://scripts/town/town_houses.gd")
const Ground := preload("res://scripts/town/town_ground.gd")

## Room for the pieces of the widest town, 8 lots, and no number of lots needs more.
const FENCE_PICKETS_ROOM := 256
const FENCES_ROOM := 40
## A newest and three older rewards on each of 8 lots.
const TALL_ROOM := 32
## The most near trees and bushes there ever are.
const TREES_ROOM := 12
const BUSHES_ROOM := 27
## A toy's shade and a reward's, as (foot radius, height) at a scale of 1: the reward meshes are about 40 units high.
const TOY_SHADE := Vector2(0.75, 2.2)
const TALL_SHADE := Vector2(24.0, 36.0)
const LOW_SHADE := Vector2(24.0, 6.0)
## The woods' leaves in three tints, so that it is not one green wall.
const WOOD_TINTS: Array[Color] = [Color(1, 1, 1), Color(0.9, 0.95, 0.9), Color(1, 1, 0.86)]

var _holder: Node3D
var _kit := Kit.new()
var _layout: Layout
## For each lot: how many older rewards it holds and whether it holds a newest one.
var _older := PackedInt32Array()
var _rewarded: Array[bool] = []
var _out: Array[bool] = []


func _init(holder: Node3D) -> void:
	_holder = holder
	_older.resize(Layout.LOTS_MOST)
	_rewarded.resize(Layout.LOTS_MOST)
	_out.resize(Layout.LOTS_MOST)


## All steps for this layout, in the order a picture of the town would want them.
func steps(layout: Layout) -> Array[Step]:
	_layout = layout
	var out: Array[Step] = [
		Step.new("ground", _fixed.bind("Ground", Ground.grass)),
		Step.new("street", _fixed.bind("Street", Ground.street)),
		Step.new("pond", _pond),
		Step.new("lawns", _lawns),
		Step.new("flowers", _flowers),
		Step.new("pickets", _pickets),
		Step.new("rails", _rails),
	]
	for i in Houses.ROOFS.size():
		out.append(Step.new("houses", _houses.bind(i)))
	out.append_array([
		Step.new("woods", _woods),
		Step.new("trees", _trees),
		Step.new("bushes", _bushes),
		Step.new("shades", _toy_shades),
		Step.new("shades", _tall_shades),
		Step.new("shades", _low_shades),
	] as Array[Step])
	return out


## What a lot holds, for the shade under it: its older rewards (0 to 3) and whether it has a newest one.
func set_held(lot: int, older: int, rewarded: bool) -> void:
	_older[lot] = older
	_rewarded[lot] = rewarded
	if _holder.has_node("ShadeTall"):
		_tall_shades()
	if _holder.has_node("ShadeLow"):
		_low_shades()


## Whether a lot's toy has walked out, so that no shade stays where it stood.
func set_out(lot: int, out: bool) -> void:
	_out[lot] = out
	if _holder.has_node("ShadeToys"):
		_toy_shades()


# The champions stand on the street: the pond before it makes way, and a paved square takes the green's place.
func _pond() -> void:
	var party_ends := _layout.end != null
	_fixed("Pond", Ground.pond)
	(_holder.get_node("Pond") as Node3D).visible = not party_ends
	if party_ends:
		_fixed("Square", Ground.square)
	if _holder.has_node("Square"):
		(_holder.get_node("Square") as Node3D).visible = party_ends


func _fixed(node_name: String, make: Callable) -> void:
	if not _holder.has_node(node_name):
		var mesh: ArrayMesh = make.call(_kit)
		_kit.instance(mesh, node_name, false, _holder)


# The node that draws one repeated piece, made with its mesh the first time.
func _many(node_name: String, make: Callable, room: int, tinted := false) -> MultiMesh:
	var found := _holder.get_node_or_null(node_name) as MultiMeshInstance3D
	if found != null:
		return found.multimesh
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = tinted
	many.mesh = make.call()
	many.instance_count = room
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holder.add_child(node)
	return many


func _put(many: MultiMesh, places: Array[Transform3D]) -> void:
	for i in places.size():
		many.set_instance_transform(i, places[i])
	many.visible_instance_count = places.size()


func _lawns() -> void:
	_put(_many("Lawns", Ground.lawn.bind(_kit), Layout.LOTS_MOST), Places.lawns(_layout))


func _flowers() -> void:
	_put(_many("Flowers", Plants.flowers.bind(_kit), Layout.LOTS_MOST * 2), Places.flowers(_layout))


func _pickets() -> void:
	_put(_many("Pickets", Ground.picket.bind(_kit), FENCE_PICKETS_ROOM), Places.pickets(_layout))


func _rails() -> void:
	_put(_many("Rails", Ground.rail.bind(_kit), FENCES_ROOM), Places.rails(_layout))


func _houses(roof: int) -> void:
	var places := Places.houses(roof, Houses.ROOFS.size())
	_put(_many("House%d" % roof, Houses.mesh.bind(_kit, Houses.ROOFS[roof]), places.size()), places)


func _woods() -> void:
	var places := Places.woods()
	var many := _many("Woods", Plants.far_tree.bind(_kit), places.size(), true)
	_put(many, places)
	for i in places.size():
		# A step of 7 scatters the tints, so that neighbors seldom share one.
		many.set_instance_color(i, WOOD_TINTS[(i * 7 / 3) % WOOD_TINTS.size()])


func _trees() -> void:
	var places := Places.trees(_layout)
	_put(_many("Trees", Plants.tree.bind(_kit), TREES_ROOM), places)


func _bushes() -> void:
	var places := Places.bushes(_layout)
	_put(_many("Bushes", Plants.bush.bind(_kit), BUSHES_ROOM), places)


func _shade_at(at: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(size, 1, size)), at)


func _shade_mesh(foot: Vector2) -> Callable:
	return Plants.shade.bind(_kit, foot.x, foot.y, Ground.LAWN)


func _toy_shades() -> void:
	var places: Array[Transform3D] = []
	for i in _layout.count:
		if not _out[i]:
			places.append(_shade_at(_layout.lots[i].toy, _layout.lots[i].toy_scale))
	_put(_many("ShadeToys", _shade_mesh(TOY_SHADE), Layout.LOTS_MOST), places)


func _tall_shades() -> void:
	var places: Array[Transform3D] = []
	for i in _layout.count:
		var lot := _layout.lots[i]
		if _rewarded[i]:
			places.append(_shade_at(lot.newest, lot.newest_scale))
		for k in mini(_older[i], lot.older.size()):
			places.append(_shade_at(lot.older[k], lot.older_scale))
	_put(_many("ShadeTall", _shade_mesh(TALL_SHADE), TALL_ROOM), places)


# Under the empty stand of a lot without a newest reward.
func _low_shades() -> void:
	var places: Array[Transform3D] = []
	for i in _layout.count:
		if not _rewarded[i]:
			places.append(_shade_at(_layout.lots[i].newest, _layout.lots[i].newest_scale))
	_put(_many("ShadeLow", _shade_mesh(LOW_SHADE), Layout.LOTS_MOST), places)
