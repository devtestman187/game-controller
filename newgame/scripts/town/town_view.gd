## The town standing still, put together from data only: scenery, one holder for each lot, camera, light and signs.
## It is built as a list of small steps; each lot's nodes are under that lot's own holder. Nothing casts a shadow.
extends Node3D

## A lot was built or swapped in by a step.
signal lot_stood(index: int, holder: Node3D)

const Kit:= preload("res://scripts/speed_kit.gd")
const Layout := preload("res://scripts/town/town_layout.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Pieces := preload("res://scripts/town/town_pieces.gd")
const Plants := preload("res://scripts/town/town_plants.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const RewardMaker := preload("res://scripts/town/town_reward.gd")
const Shelf := preload("res://scripts/town/town_shelf.gd")
const Signs := preload("res://scripts/town/town_signs.gd")
const SignData := preload("res://scripts/town/town_sign_data.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Lots := preload("res://scripts/town/town_lots.gd")
const TownMesh := preload("res://scripts/town/town_mesh.gd")
const Ahead := preload("res://scripts/town/town_ahead.gd")
const Champions := preload("res://scripts/town/town_champions.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## The daylight the approved pictures were made with: a warm sun and a cool light from all around.
const SUN_COLOR := Color("#fff2da")
const SUN_ENERGY := 0.62
const AIR_COLOR := Color("#e8eeff")
const AIR_ENERGY := 0.5
## Deep enough under the ground that the speck is never seen.
const WARM_DEPTH := 3.0

var camera := Camera3D.new()
var signs := Signs.new()
var ahead := Ahead.new()

var _kit := Kit.new()
var _rewards := RewardMaker.new(_kit)
var _lots: Lots
var _pieces: Pieces
var _champions: Champions
## The numbers of lots and champions the pieces stand for; zero while they are being moved.
var _pieces_for := Vector2i.ZERO
## What the standing signs say.
var _signed: Array = []
## The scenery and the lots.
var _built := Node3D.new()


func _init() -> void:
	var toys := Toy.new(_kit)
	_lots = Lots.new(_built, toys, _rewards)
	_lots.stood.connect(lot_stood.emit)
	_champions = Champions.new(_built, toys, _rewards)
	_pieces = Pieces.new(_built)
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
	ahead.name = "Ahead"
	add_child(ahead)


func _ready() -> void:
	camera.make_current()


## The maker that keeps the town's reward meshes: a mesh asked of it again is not built again.
func reward_maker() -> RewardMaker:
	return _rewards


## Builds it all at once. `lots` in street order; `above_px` and `below_px` are kept free for what the page puts there.
func show_town(lots: Array[ViewLot], above_px: float, below_px: float) -> void:
	ahead.run_now(steps(lots, above_px, below_px))


## Builds or changes the town one piece a picture; `ahead.done` says when it stands. Keep it in the tree and drawn
## meanwhile (under a card), so that a shader's first use falls in these pictures.
func prepare(lots: Array[ViewLot], above_px: float, below_px: float) -> void:
	ahead.build(steps(lots, above_px, below_px))


## The steps from what stands to this data, to be run in order while in the tree; none when it all stands.
func steps(lots: Array[ViewLot], above_px: float, below_px: float) -> Array[Step]:
	var layout := Layout.new(lots.size())
	var screen := get_viewport().get_visible_rect().size
	var winners := Champions.winners(lots, layout.count)
	var won := winners.size()
	if won > 0:
		layout.stage(winners, Champions.at_home(lots, layout.count), screen, below_px)
	var out: Array[Step] = []
	var eye := layout.camera(screen, above_px, below_px)
	if camera.transform != eye:
		out.append(Step.new("camera", camera.set_transform.bind(eye), true))
	if not _built.has_node("Warm"):
		out.append(Step.new("warm", _warm))
	# The pond makes way for the champions, so their number places the pieces too.
	var places := Vector2i(layout.count, won)
	if _pieces_for != places:
		_pieces_for = Vector2i.ZERO
		var pieces := _pieces.steps(layout)
		for piece in pieces:
			piece.shows = true
		out.append_array(pieces)
		out.append(Step.new("pieces", set.bind("_pieces_for", places), true))
	out.append_array(_lots.steps(lots, layout, _pieces))
	out.append_array(_champions.steps(lots, layout))
	var data: Array[SignData] = []
	for i in mini(lots.size(), layout.count):
		data.append(_sign_of(lots[i], layout.lots[i]))
	var said := _said(data, [screen, above_px, below_px, signs.sides, layout.count, winners, PlayerColors.active()])
	if said != _signed or not signs.is_whole():
		# Not known until the list has run: one thrown out after the signs were written must write them again.
		_signed = []
		out.append_array(signs.steps(data, layout, camera, above_px, below_px))
		out.append(Step.new("signed", set.bind("_signed", said), true))
	# The end of the party over a town that stands: its large toys and all with them come in one picture.
	if layout.end != null and _built.has_node("Lot0"):
		return _at_once(out)
	return out


# What only gets things ready stays a piece a picture; what changes the picture follows it in one step, in its order.
static func _at_once(steps_in: Array[Step]) -> Array[Step]:
	var out: Array[Step] = []
	var shown: Array[Step] = []
	for step in steps_in:
		if step.shows:
			shown.append(step)
		else:
			out.append(step)
	if not shown.is_empty():
		out.append(Step.new("change", _run_all.bind(shown), true))
	return out


static func _run_all(steps_in: Array[Step]) -> void:
	for step in steps_in:
		step.run.call()


static func _said(data: Array[SignData], screen: Array) -> Array:
	var out := screen.duplicate()
	for one in data:
		out.append([one.taken, one.name, one.color, one.points, one.more, one.ready, one.away, one.hat, one.animal,
			one.face])
	return out


# One speck under the ground, in front of the camera: the first picture that draws the town's material is this one's.
func _warm() -> void:
	var mesh := BoxMesh.new()
	mesh.material = _kit.material
	var speck := TownMesh.node(_built, "Warm", mesh)
	speck.position = Vector3.DOWN * WARM_DEPTH


static func _sign_of(lot: ViewLot, at: Layout.Lot) -> SignData:
	if lot.free:
		return SignData.new()
	var out: SignData = SignData.of(lot.name, lot.look.color, lot.points)
	out.seat = lot.seat
	out.hat = lot.look.hat
	out.animal = lot.look.animal
	out.face = lot.look.face
	out.more = Shelf.of(at, lot.rewards).more
	out.ready = lot.ready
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
