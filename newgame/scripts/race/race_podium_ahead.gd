## Everything the Rally's ending needs, built while the count runs, one step a picture, and then drawn once under the
## ground, where the race's camera looks and nothing shows: the renderer compiles there what it has not seen, so the
## ending's first picture builds and compiles nothing. Its nodes are its own to free: drop() must be called.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Stage := preload("res://scripts/race/race_podium.gd")
const SkyShow := preload("res://scripts/race/race_podium_sky.gd")
const Cast := preload("res://scripts/race/race_podium_cast.gd")
const Look := preload("res://scripts/race/race_podium_look.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")

## The town's repeated things that wear the ending's town paint.
const TOWN: Array[String] = ["Houses*", "Trees", "Bushes", "PoolBushes"]
## While drawn in hiding: how far under the ground the stage stands and how small it and its sky are, in the
## fountain's units, so that all of it lies under the board and within the race camera's sight.
const WARM_AT := Vector3(0, -4.0, 0)
const WARM_SIZE := 0.3
const WARM_SKY_SIZE := 0.05
## A time of the ending at which the water, the fireworks and the confetti are all there.
const WARM_S := 3.0
## How many pictures it stays under the ground.
const WARM_PICTURES := 2

var stage: Stage
var camera: Camera3D
var sky: SkyShow
## One paint for all of the town's things.
var town := Look.town_paint()
var town_nodes: Array[MultiMeshInstance3D] = []

var _view: Node
var _scene: Node3D
var _session: RaceSession
var _fov: float
var _todo: Array[Callable] = []
## The town's things as drawn in hiding.
var _stand_ins: Array[Node] = []


func _init(view: Node, scene: Node3D, session: RaceSession, fov: float) -> void:
	_view = view
	_scene = scene
	_session = session
	_fov = fov
	_todo = [_make_stage, _make_camera, _make_sky, _find_town, _warm_on]
	for i in WARM_PICTURES:
		_todo.append(func() -> void: pass)
	_todo.append(_warm_off)


## One piece of what is left; nothing once all is done. The stage's own pieces come straight after it is made.
func step() -> void:
	if stage != null and stage.left() > 0:
		stage.step()
	elif not _todo.is_empty():
		var piece: Callable = _todo.pop_front()
		piece.call()


func finish() -> void:
	while not _todo.is_empty() or (stage != null and stage.left() > 0):
		step()


func drop() -> void:
	_todo.clear()
	_clear_stand_ins()
	for node: Node in [stage, camera, sky]:
		if is_instance_valid(node):
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.queue_free()
	stage = null
	camera = null
	sky = null


func _humans() -> Array[String]:
	var out: Array[String] = []
	for player in _session.players:
		out.append(player.id)
	return out


func _ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(_session.sim.cars.keys())
	return out


func _make_stage() -> void:
	var standing := Cast.who(_ids(), _humans()).size()
	stage = Stage.new(Cars.looks_for(_ids(), _session.players), clampi(standing, 2, 3))
	stage.visible = false
	_scene.find_child("Fountain", true, false).add_child(stage)


func _make_camera() -> void:
	camera = Camera3D.new()
	camera.near = 1.0
	camera.far = 600.0
	_view.add_child(camera)


# The fireworks get the winners' colors when they are known.
func _make_sky() -> void:
	var inks: Array[Color] = [Color.WHITE]
	sky = SkyShow.new(_fov, inks)


func _find_town() -> void:
	town_nodes.clear()
	for pattern in TOWN:
		for node in _scene.find_children(pattern, "MultiMeshInstance3D", true, false):
			town_nodes.append(node as MultiMeshInstance3D)


func _warm_on() -> void:
	stage.arrange(Cast.who(_ids(), _humans()))
	stage.position = WARM_AT
	stage.scale = Vector3.ONE * WARM_SIZE
	stage.visible = true
	stage.pose(WARM_S)
	sky.scale = Vector3.ONE * WARM_SKY_SIZE
	stage.add_child(sky)
	sky.pose(WARM_S, 1.0)
	# The same meshes in the same kind of node as the town's, so that the same is compiled.
	for node in town_nodes:
		var copy := MultiMeshInstance3D.new()
		copy.multimesh = node.multimesh
		copy.material_override = town
		copy.cast_shadow = node.cast_shadow
		stage.add_child(copy)
		_stand_ins.append(copy)


func _warm_off() -> void:
	_clear_stand_ins()
	stage.visible = false
	stage.position = Vector3.ZERO
	stage.scale = Vector3.ONE
	sky.scale = Vector3.ONE
	sky.visible = false
	sky.get_parent().remove_child(sky)
	camera.add_child(sky)


func _clear_stand_ins() -> void:
	for node in _stand_ins:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.queue_free()
	_stand_ins.clear()
