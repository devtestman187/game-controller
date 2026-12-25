## The town standing still, put together from data only: scenery, one holder for each lot, camera, light and signs.
## It is built as a list of small steps; each lot's nodes are under that lot's own holder. Nothing casts a shadow.
extends Node3D

const Kit := preload("res://scripts/speed_kit.gd")
const Layout := preload("res://scripts/town/town_layout.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Pieces := preload("res://scripts/town/town_pieces.gd")
const Plants := preload("res://scripts/town/town_plants.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const RewardMaker := preload("res://scripts/town/town_reward.gd")
const Shelf := preload("res://scripts/town/town_shelf.gd")
const ShelfPlace := preload("res://scripts/town/town_shelf_place.gd")
const Signs := preload("res://scripts/town/town_signs.gd")
const SignData := preload("res://scripts/town/town_sign_data.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Fit := preload("res://scripts/town/town_fit.gd")
const Message := preload("res://scripts/join/message.gd")

## The daylight the approved pictures were made with: a warm sun and a cool light from all around.
const SUN_COLOR := Color("#fff2da")
const SUN_ENERGY := 0.62
const AIR_COLOR := Color("#e8eeff")
const AIR_ENERGY := 0.5

var camera := Camera3D.new()
var signs := Signs.new()

var _kit := Kit.new()
var _toys: Toy
var _rewards: RewardMaker
var _pieces: Pieces
var _layout: Layout
## Everything that is built anew with the data: the scenery and the lots.
var _built := Node3D.new()


func _init() -> void:
	_toys = Toy.new(_kit)
	_rewards = RewardMaker.new(_kit)
	_built.name = "Built"
	add_child(_built)
	camera.name = "Camera"
	camera.fov = Layout.FOV_DEG
	add_child(camera)
	_light()
	var over := CanvasLayer.new()
	over.name = "Over"
	add_child(over)
	signs.name = "Signs"
	over.add_child(signs)


func _ready() -> void:
	camera.make_current()


## Builds it all at once. `lots` in street order; `above_px` and `below_px` are kept free for what the page puts there.
func show_town(lots: Array[ViewLot], above_px: float, below_px: float) -> void:
	for step in steps(lots, above_px, below_px):
		step.run.call()


## Takes down what stood and returns the steps that build the town for this data, to be run in order while in the tree.
func steps(lots: Array[ViewLot], above_px: float, below_px: float) -> Array[Step]:
	for child in _built.get_children():
		_built.remove_child(child)
		child.free()
	_layout = Layout.new(lots.size())
	_pieces = Pieces.new(_built)
	var out := _pieces.steps(_layout)
	for i in mini(lots.size(), _layout.count):
		var holder := Node3D.new()
		holder.name = "Lot%d" % i
		_built.add_child(holder)
		out.append_array(_lot_steps(i, lots[i], holder))
	out.append(Step.new("camera", _aim.bind(above_px, below_px)))
	out.append(Step.new("signs", _write_signs.bind(lots, above_px, below_px)))
	return out


func _lot_steps(index: int, lot: ViewLot, holder: Node3D) -> Array[Step]:
	var at := _layout.lots[index]
	var out: Array[Step] = []
	var won: Array[RewardMaker.Reward] = []
	if not lot.free:
		won = lot.rewards
	var shelf := Shelf.of(at, won)
	out.append(Step.new("held", _pieces.set_held.bind(index, shelf.older_count(), shelf.has_newest())))
	if shelf.places.is_empty():
		var look: RewardMaker.PlayerLook = null if lot.free else lot.look
		out.append(Step.new("reward", _stand.bind(holder, look, at.newest, at.newest_scale)))
	for n in shelf.places.size():
		var place := shelf.places[n]
		if place.reward.kind == Message.REWARD_CAR or (place.newest and place.reward.kind == Message.REWARD_CUP):
			out.append(Step.new("car", _rewards.ready_car.bind(lot.look)))
		elif place.reward.kind == Message.REWARD_STATUE:
			out.append(Step.new("model", RewardMaker.load_model.bind(place.reward.puzzle)))
		out.append(Step.new("reward", _reward.bind(holder, lot.look, place, n, at.middle_x)))
	if not lot.free:
		out.append(Step.new("toy", _toy.bind(holder, lot, at.toy, at.toy_scale)))
	return out


static func _put(holder: Node3D, node: Node3D, node_name: String, at: Vector3, size: float) -> void:
	node.name = node_name
	node.position = at
	node.scale = Vector3.ONE * size
	holder.add_child(node)


func _stand(holder: Node3D, look: RewardMaker.PlayerLook, at: Vector3, size: float) -> void:
	_put(holder, _rewards.stand(look), "Reward0", at, size)


func _reward(holder: Node3D, look: RewardMaker.PlayerLook, place: ShelfPlace, number: int, middle_x: float) -> void:
	var made := _rewards.make(place.reward, look, place.newest)
	var size := Fit.size_on_lot(made, place.at.x, place.scale, middle_x, _layout.apart)
	_put(holder, made, "Reward%d" % number, place.at, size)


func _toy(holder: Node3D, lot: ViewLot, at: Vector3, size: float) -> void:
	_put(holder, _toys.make(lot.look, lot.cheers, not lot.here), "Toy", at, size)


func _aim(above_px: float, below_px: float) -> void:
	camera.transform = _layout.camera(get_viewport().get_visible_rect().size, above_px, below_px)


func _write_signs(lots: Array[ViewLot], above_px: float, below_px: float) -> void:
	var data: Array[SignData] = []
	for i in mini(lots.size(), _layout.count):
		data.append(_sign_of(lots[i], _layout.lots[i]))
	signs.show_signs(data, _layout, camera, above_px, below_px)


static func _sign_of(lot: ViewLot, at: Layout.Lot) -> SignData:
	if lot.free:
		return SignData.new()
	var out: SignData = SignData.of(lot.name, lot.look.color, lot.points)
	out.seat = lot.seat
	out.more = Shelf.of(at, lot.rewards).more
	out.ready = lot.ready
	out.leads = lot.leads
	out.away = not lot.here
	return out


func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Kit.GRASS
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AIR_COLOR
	env.ambient_light_energy = AIR_ENERGY
	var world := WorldEnvironment.new()
	world.name = "World"
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = SUN_COLOR
	sun.light_energy = SUN_ENERGY
	sun.shadow_enabled = false
	sun.basis = Basis.looking_at(Plants.SUN_WAY.normalized())
	add_child(sun)
