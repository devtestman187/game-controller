## A reward on its stand in the player's color, its foot at the node's origin, in the stand's units (scale it by the
## lot's newest_scale or older_scale). Each call builds at most one mesh, and only the first time it is asked for.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Message := preload("res://scripts/join/message.gd")
const Finished := preload("res://scripts/shape/shape_finished_models.gd")
const ModelData := preload("res://scripts/shape/models/model_data.gd")
const ToyModel := preload("res://scripts/shape/models/toy_model.gd")
const ShapeLoader := preload("res://scripts/shape/shape_loader.gd")
const Stand := preload("res://scripts/town/town_stand.gd")
const Cup := preload("res://scripts/town/town_cup.gd")
const Picture := preload("res://scripts/town/town_picture.gd")
const TownMesh := preload("res://scripts/town/town_mesh.gd")

## Turned a little toward the viewer's left, as the approved look has it.
const TURN_DEG := -12.0
## The windmill's sails stand as a cross.
const SAILS := PI / 4.0

static var _built: Dictionary[String, ArrayMesh] = {}
static var _models: Dictionary[String, ModelData] = {}

var _kit: Kit
var _cup: Cup


func _init(kit: Kit) -> void:
	_kit = kit
	_cup = Cup.new(kit)


## The puzzle's finished model, read once; null when it has none. Worth a step of its own: it reads a file.
static func load_model(puzzle: String) -> ModelData:
	if not _models.has(puzzle):
		var data := Finished.load_data(puzzle)
		if data != null and data.light_arrays.size() != Mesh.ARRAY_MAX:
			data = null
		_models[puzzle] = data
	return _models[puzzle]


## Makes the player's car ahead of the full cup or the small car that carries it, as a step of its own.
func ready_car(look: PlayerLook) -> void:
	_cup.car(look)


## `newest` is the big one; a cup that is not is the light cup.
func make(reward: Reward, look: PlayerLook, newest: bool) -> Node3D:
	var key := "%d %s" % [look.color, look.hat]
	match reward.kind:
		Message.REWARD_CUP:
			if newest:
				return _standing(_kept("cup " + key, _cup.full.bind(look)))
			return _standing(_kept("light cup " + key, _cup.light.bind(look)))
		Message.REWARD_CAR:
			return _standing(_kept("car " + key, _cup.small_car.bind(look)))
		_:
			var data := load_model(reward.puzzle)
			if data != null:
				return _statue(data, look)
			return _standing(_kept("picture %d %s" % [look.color, reward.puzzle], _picture.bind(look, reward.puzzle)))


## The empty stand: of a player who has not won yet, or wooden for a lot without a player.
func stand(look: PlayerLook = null) -> Node3D:
	if look == null:
		return _standing(_kept("stand wood", _wooden))
	return _standing(_kept("stand %d" % look.color, _bare.bind(look.ink(), Stand.GRASS)))


func _kept(key: String, build: Callable) -> ArrayMesh:
	if not _built.has(key):
		_built[key] = build.call()
	return _built[key]


func _bare(rim: Color, top: Color) -> ArrayMesh:
	var m := Models.Mesher.new()
	Stand.add(m, rim, top)
	return m.mesh(_kit.material)


# A slice of a tree trunk, with its rings.
func _wooden() -> ArrayMesh:
	var m := Models.Mesher.new()
	Stand.add(m, Kit.WOOD, Stand.WOOD_TOP)
	Stand.add_rings(m, Kit.WOOD.lightened(0.18), Stand.WOOD_TOP)
	return m.mesh(_kit.material)


# A puzzle this build does not know leaves the stand bare.
func _picture(look: PlayerLook, puzzle_id: String) -> ArrayMesh:
	var m := Models.Mesher.new()
	Stand.add(m, look.ink(), Stand.GRASS, 17.0)
	var puzzle := ShapeLoader.new().load_puzzle(puzzle_id)
	if puzzle == null:
		return _bare(look.ink(), Stand.GRASS)
	Picture.add(m, puzzle)
	return m.mesh(_kit.material)


static func _standing(mesh: ArrayMesh) -> Node3D:
	var out := Node3D.new()
	out.name = "Reward"
	TownMesh.node(out, "Mesh", mesh).rotation_degrees.y = TURN_DEG
	return out


static func _statue(data: ModelData, look: PlayerLook) -> Node3D:
	var out := Node3D.new()
	out.name = "Reward"
	var model := ToyModel.new(data.light() as ModelData, look.ink())
	model.name = "Statue"
	model.turns_by_itself = false
	model.sail_angle = SAILS
	model.rotation_degrees.y = TURN_DEG
	(model.get_node("Toy") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.add_child(model)
	return out
