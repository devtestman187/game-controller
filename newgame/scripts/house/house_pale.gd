## The pale floors over one tower, floors still to come: one mesh and one draw, each floor as high as the goal page's
## with a small prize in it (gold cup, car, statue), its foot at 0. It is built in the town's steps; after that only
## its material changes: how many floors stand and how much of them is seen.
extends MeshInstance3D

const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const Goal := preload("res://scripts/house/house_goal.gd")
const HouseLast := preload("res://scripts/house/house_last.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Step := preload("res://scripts/town/town_step.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const HousePale := preload("res://scripts/house/house_pale.gd")
const SHADER := preload("res://scripts/house/house_pale.gdshader")

const HIGH := Goal.HIGH
## The prizes are cup, car and statue, over and over.
const PRIZES := 3
const STATUE := "castle"
## Firmer than the wall behind it, so that a child can tell what it is.
const PRIZE_ALPHA := 0.85
## How much of its room's width, height and depth a prize takes at most: the whole height, to be seen from the sofa.
const PRIZE_ROOM := Vector3(0.85, 1.0, 0.8)

var _material := ShaderMaterial.new()
var _key := ""
var _count := 0
var _grown := 0.0
var _alpha := 1.0


func _init() -> void:
	_material.shader = SHADER
	material_override = _material
	show_pale(0.0, 1.0)
	shine(HouseLast.NO_SHINE)


## What builds these floors, piece by piece; only the last step changes what is seen. None if they stand already.
func steps(count: int, golden: bool, look: PlayerLook, houses: int) -> Array[Step]:
	var key := "%d %s %s %s %d" % [count, golden, look.paint_key(), look.hat, houses]
	var out: Array[Step] = []
	if key == _key:
		return out
	var own := look.copy()
	for at in mini(count, PRIZES):
		out.append(Step.new("pale prize", _prize_ahead.bind(at, own)))
	var floors: Array[Array] = []
	floors.resize(count)
	for at in count:
		out.append(Step.new("pale floor", _floor.bind(floors, at, golden, own, houses)))
	out.append(Step.new("pale commit", _commit.bind(floors, key), true))
	return out


## `grown` floors stand, 0 to all of them, the last one part grown, seen by `alpha`.
func show_pale(grown: float, alpha: float) -> void:
	_grown = grown
	_alpha = alpha
	_apply()


## A shine across these floors, its middle `at` over their foot; house_last.NO_SHINE for none.
func shine(at: float) -> void:
	_material.set_shader_parameter("glint", at)


## The steps that build the lot's pale floors in its holder go to `out`; the last one is returned, for the step that
## shows the lot. Null when it has none.
static func stand_in(holder: Node3D, lot: ViewLot, houses: int, out: Array[Step]) -> Step:
	if lot.pale <= 0:
		return null
	var pale := holder.get_node_or_null("Pale") as HousePale
	if pale == null:
		pale = HousePale.new()
		pale.name = "Pale"
		holder.add_child(pale)
	var built := pale.steps(lot.pale, lot.pale_golden, lot.look, houses)
	if built.is_empty():
		return null
	var last: Step = built.pop_back()
	out.append_array(built)
	return last


## One of these floors' height: a golden one is the last game's tall one.
static func high_of(golden: bool) -> float:
	return HIGH * (HouseFloor.GOLDEN_COUNTS if golden else 1)


static func _prize(at: int, look: PlayerLook) -> HouseStatue:
	match at % PRIZES:
		0:
			return HouseCups.gold(look.ink())
		1:
			return HouseCups.car(look)
	return HouseStatue.of(STATUE, look.ink())


# Makes the prize for the floor's step: a cup and a car are kept anyway, a statue waits for who asks next.
static func _prize_ahead(at: int, look: PlayerLook) -> void:
	if at % PRIZES == PRIZES - 1:
		HouseStatue.ahead(STATUE, look.ink())
	else:
		_prize(at, look)


# One floor with its prize, marked for the shader, as mesh arrays into its place in `into`.
func _floor(into: Array[Array], at: int, golden: bool, look: PlayerLook, houses: int) -> void:
	var made := HouseMesh.new()
	var foot := at * high_of(golden)
	made.add_pale_floor(houses, foot, look.ink(), golden)
	var room := HouseMesh.inside(HouseFloor.of("", HouseFloor.STARS_LEAST, golden), houses, foot)
	_put(made, _prize(at, look), room)
	made.mark(Vector2(at, foot))
	into[at] = made.surface()


# Stands the prize on the room's floor just behind the front pillars, as large as PRIZE_ROOM lets it be.
static func _put(made: HouseMesh, prize: HouseStatue, room: AABB) -> void:
	var corners := prize.arrays.duplicate()
	var points: PackedVector3Array = corners[Mesh.ARRAY_VERTEX]
	var painted: PackedColorArray = corners[Mesh.ARRAY_COLOR]
	var colors := painted.duplicate()
	for i in colors.size():
		colors[i] = Color(colors[i], PRIZE_ALPHA)
	corners[Mesh.ARRAY_COLOR] = colors
	var box := HouseStatue.box_of(points)
	var fit := room.size * PRIZE_ROOM / box.size
	var size := minf(fit.x, minf(fit.y, fit.z))
	var stands := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var at := Vector3(room.get_center().x, room.position.y, room.end.z - HouseMesh.PILLAR - box.size.z * size * 0.5)
	made.add_corners(corners, Transform3D(Basis.from_scale(Vector3.ONE * size), at - stands * size))


func _commit(floors: Array[Array], key: String) -> void:
	var whole := HouseMesh.new()
	for arrays in floors:
		whole.add_corners(arrays, Transform3D.IDENTITY)
	mesh = null if floors.is_empty() else whole.mesh(_material)
	_count = floors.size()
	_key = key
	_apply()


func _apply() -> void:
	var grown := clampf(_grown, 0.0, _count)
	var alpha := clampf(_alpha, 0.0, 1.0)
	_material.set_shader_parameter("grown", grown)
	_material.set_shader_parameter("albedo", Color(1, 1, 1, alpha))
	visible = mesh != null and grown > 0.0 and alpha > 0.0
