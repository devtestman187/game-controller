## The 3D scene of a phone's own lot: this player's trophy house with the toy on its roof, before its own small
## backdrop, and the camera. Built a piece a picture; no name or star count is written, the page's card says them.
extends Node3D

const House := preload("res://scripts/house/house.gd")
const Light := preload("res://scripts/house/house_light.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Backdrop := preload("res://scripts/party/screens/phone_backdrop.gd")
const Surround := preload("res://scripts/house/house_sky.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Ahead := preload("res://scripts/town/town_ahead.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Plants := preload("res://scripts/town/town_plants.gd")

## What the standing toy was made for.
const TOY_FOR := "toy_for"
## The one house is as wide as a street of few (house_sizes.gd).
const HOUSES := 1

var camera := Camera3D.new()
var ahead := Ahead.new()
var floors: Array[HouseFloor] = []

var _kit := Kit.new()
var _toys := Toy.new(_kit)
var _built := Node3D.new()


func _init() -> void:
	_built.name = "Built"
	add_child(_built)
	camera.name = "Camera"
	camera.fov = Layout.FOV_DEG
	add_child(camera)
	ahead.name = "Ahead"
	add_child(ahead)
	_light()


func _ready() -> void:
	camera.make_current()


## The body of this player's toy at rest, smiling.
func calm_body(look: PlayerLook) -> Mesh:
	var toy := _toys.make(look)
	var out := (toy.get_node("Body") as MeshInstance3D).mesh
	toy.free()
	return out


## The steps from what stands to this lot, to be run in order while in the tree; only the last one changes what is seen.
func steps(lot: ViewLot) -> Array[Step]:
	var out: Array[Step] = []
	if not _built.has_node("Backdrop"):
		out.append_array(Backdrop.steps(_built, _kit))
	var holder := _holder()
	var want := Entry.floors(lot.entries)
	out.append_array(_toys.ready_steps(lot.look, lot.cheers, false))
	var grown := (holder.get_node("House") as House).steps(want, lot.look, HOUSES, true)
	var commit: Step = grown.pop_back()
	out.append_array(grown)
	out.append(Step.new("lot", func() -> void:
		if commit != null:
			commit.run.call()
		_finish(holder, lot, want), true))
	return out


## Aims for the house as it stands: `safe` is the screen part the layout may use (its left share is the card's), and
## `progress` 0 is the foot of the house, 1 its newest floors.
func aim(view: Vector2, safe: Rect2, progress: float) -> void:
	camera.transform = Layout.phone(floors, view, safe, progress)
	var backdrop := _built.get_node_or_null("Backdrop") as Node3D
	if backdrop != null:
		Backdrop.follow(backdrop, camera.position.y)


func _holder() -> Node3D:
	var out := _built.get_node_or_null("Lot0") as Node3D
	if out == null:
		out = Node3D.new()
		out.name = "Lot0"
		out.visible = false
		var made := House.new()
		made.name = "House"
		out.add_child(made)
		_built.add_child(out)
	return out


# The toy takes its place on the house as it now is, with the crown if the party is won, and all of it is shown.
func _finish(holder: Node3D, lot: ViewLot, want: Array[HouseFloor]) -> void:
	floors = want
	var toy_for := [lot.look.paint_key(), lot.look.hat, lot.cheers, lot.champion]
	var toy := holder.get_node_or_null("Toy") as Node3D
	if toy == null or holder.get_meta(TOY_FOR) != toy_for:
		if toy != null:
			holder.remove_child(toy)
			toy.free()
		toy = _toys.make(lot.look, lot.cheers, false)
		if lot.champion:
			Crown.put_on(toy, _toys.material()).visible = true
		holder.add_child(toy)
		holder.set_meta(TOY_FOR, toy_for)
	toy.position = (holder.get_node("House") as House).toy_spot()
	holder.visible = true


func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Surround.SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Light.AIR_COLOR
	env.ambient_light_energy = Light.AIR_ENERGY
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Light.SUN_COLOR
	sun.light_energy = Light.SUN_ENERGY
	sun.shadow_enabled = false
	sun.basis = Basis.looking_at(Plants.SUN_WAY.normalized())
	add_child(sun)
