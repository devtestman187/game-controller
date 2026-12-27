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
const Fit := preload("res://scripts/town/town_fit.gd")
const Cup := preload("res://scripts/town/town_cup.gd")
const Picture := preload("res://scripts/town/town_picture.gd")
const TownMesh := preload("res://scripts/town/town_mesh.gd")
const Step := preload("res://scripts/town/town_step.gd")
const KeptFew := preload("res://scripts/kept_few.gd")

## Turned a little toward the viewer's left, as the approved look has it.
const TURN_DEG := -12.0
## The warming statue: deep under the ground, and small enough to stay there.
const WARM_DEPTH := 3.0
const WARM_SIZE := 0.02

## Eight players' cups, cars and stands are 4.3 MB, and a few statue pictures.
const MOST_BYTES := 5000000

static var _built := KeptFew.new(MOST_BYTES)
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


## The pieces that make `reward`'s mesh ahead of make(), each a step of its own; none for what is made already, or
## was asked for in `asked`.
func ready_steps(reward: Reward, look: PlayerLook, newest: bool, asked: Dictionary[String, bool]) -> Array[Step]:
	if reward.kind == Message.REWARD_STATUE:
		# The light copy is made with the first look at it.
		return [Step.new("model", _ready_model.bind(reward.puzzle))]
	var key := _key(reward, look, newest)
	if _built.has(key) or asked.has(key):
		return []
	asked[key] = true
	var out: Array[Step] = []
	if reward.kind == Message.REWARD_CAR or (newest and reward.kind == Message.REWARD_CUP):
		if not asked.has("car"):
			asked["car"] = true
			out.append_array(_cup.car_steps(look))
	if reward.kind == Message.REWARD_CUP:
		out.append(Step.new("cup part", _cup.ready_part.bind(look, newest)))
	out.append(Step.new("mesh", _ready_mesh.bind(reward, look, newest)))
	return out


static func _ready_model(puzzle: String) -> void:
	var data := load_model(puzzle)
	if data != null:
		Fit.statue_size(data.light() as ModelData)


## Draws the statue's shader once, under the ground, so that its first use is a picture of its own.
func warm(under: Node3D, reward: Reward, look: PlayerLook) -> void:
	var data := load_model(reward.puzzle)
	if data == null:
		return
	var old := under.get_node_or_null("WarmStatue")
	if old != null:
		# Drawn once already.
		(old as Node3D).visible = false
		return
	var out := statue(data, look)
	out.name = "WarmStatue"
	out.position = Vector3.DOWN * WARM_DEPTH
	out.scale = Vector3.ONE * WARM_SIZE
	under.add_child(out)


static func _key(reward: Reward, look: PlayerLook, newest: bool) -> String:
	var whose := "%s %s" % [look.paint_key(), look.hat]
	match reward.kind:
		Message.REWARD_CUP:
			return ("cup " if newest else "light cup ") + whose
		Message.REWARD_CAR:
			return "car " + whose
		_:
			return "picture %s %s" % [look.paint_key(), reward.puzzle]


func _ready_mesh(reward: Reward, look: PlayerLook, newest: bool) -> ArrayMesh:
	var key := _key(reward, look, newest)
	match reward.kind:
		Message.REWARD_CUP:
			return _kept(key, _cup.full.bind(look) if newest else _cup.light.bind(look))
		Message.REWARD_CAR:
			return _kept(key, _cup.small_car.bind(look))
		_:
			return _kept(key, _picture.bind(look, reward.puzzle))


## `newest` is the big one; a cup that is not is the light cup.
func make(reward: Reward, look: PlayerLook, newest: bool) -> Node3D:
	if reward.kind == Message.REWARD_STATUE:
		var data := load_model(reward.puzzle)
		if data != null:
			return statue(data, look)
	return _standing(_ready_mesh(reward, look, newest))


## The cup a champion holds up beside them: gold, and without a car or a head in it.
func champion_cup(look: PlayerLook) -> Node3D:
	return _standing(champion_cup_mesh(look))


## Its mesh alone, made ahead: no node that nothing would free.
func champion_cup_mesh(look: PlayerLook) -> ArrayMesh:
	return _kept("champion cup %s" % look.paint_key(), _cup.plain.bind(look.ink()))


## The empty stand: of a player who has not won yet, or wooden for a lot without a player.
func stand(look: PlayerLook = null) -> Node3D:
	if look == null:
		return _standing(_kept("stand wood", _wooden))
	return _standing(_kept("stand %s" % look.paint_key(), _bare.bind(look.ink(), Stand.GRASS)))


func _kept(key: String, build: Callable) -> ArrayMesh:
	if not _built.has(key):
		var mesh: ArrayMesh = build.call()
		_built.put(key, mesh, KeptFew.mesh_bytes(mesh))
	return _built.take(key)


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


## A finished model as a statue, at the size that fills its place.
static func statue(data: ModelData, look: PlayerLook) -> Node3D:
	var out := Node3D.new()
	out.name = "Reward"
	var light := data.light() as ModelData
	var model := ToyModel.new(light, look.ink())
	model.name = "Statue"
	model.turns_by_itself = false
	model.sail_angle = Fit.SAILS
	model.scale = Vector3.ONE * Fit.statue_size(light)
	model.rotation_degrees.y = TURN_DEG
	(model.get_node("Toy") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.add_child(model)
	return out
