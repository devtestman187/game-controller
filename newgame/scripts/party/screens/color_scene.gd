## The still scene behind one choice of "Colorblind mode": eight of the town's toys with ears (the bear's) and arms down in two rows
## of four, in color number order, the back row on the town's lawn and the front row on the road, under the town's own
## light, so that a color here is the color in the game. The three sets differ in the toys' meshes alone. It is drawn one
## time, in a world of its own.
extends RefCounted

const PlayerColors := preload("res://scripts/player_colors.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Light := preload("res://scripts/house/house_light.gd")
const Ground := preload("res://scripts/town/town_ground.gd")
const Plants := preload("res://scripts/town/town_plants.gd")

## The picture: 1.75 as wide as high, at more dots than the widest choice shows it.
const SIZE_PX := Vector2i(1120, 640)
const ANIMAL := "bear"
const COLUMNS := 4
## The places, in the town's units: between two columns, and the two rows toward the viewer.
const COLUMN_STEP := 3.7
const BACK_ROW := -2.6
const FRONT_ROW := 4.4
## The road starts here and reaches past the picture's foot: the back row stands behind it.
const ROAD_FROM := 1.4
const GROUND_WIDE := 80.0
const GROUND_DEEP := 60.0
const ROAD_DEEP := 10.0
## The lawn lies this far under the road, so the two do not flicker.
const LAWN_UNDER := 0.02
## A camera without perspective keeps both rows the same size. Its height in the town's units holds both rows whole.
const VIEW_HIGH := 8.2
const VIEW_AT := Vector3(0, 1.59, 0.9)
const VIEW_TILT_DEG := 34.0
const VIEW_FAR := 30.0

## The grounds' paints by color, kept: a paint made anew is a shader compiled anew, some 50 ms for each scene.
static var _paints: Dictionary[Color, StandardMaterial3D] = {}


static func build(set_number: int) -> SubViewport:
	var view := SubViewport.new()
	view.size = SIZE_PX
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var road_middle := ROAD_FROM + ROAD_DEEP / 2.0
	view.add_child(_ground("Lawn", Ground.LAWN, Vector3(0, -LAWN_UNDER, 0), Vector2(GROUND_WIDE, GROUND_DEEP)))
	view.add_child(_ground("Road", Kit.ROAD, Vector3(0, 0, road_middle), Vector2(GROUND_WIDE, ROAD_DEEP)))
	_add_toys(view, set_number)
	view.add_child(_camera())
	view.add_child(_sun())
	view.add_child(_air())
	return view


## Builds one toy's meshes ahead of build(): a toy takes some ms, so a page asks for one a frame. The set in use is
## switched and put back as in _add_toys().
static func ready_toy(set_number: int, color: int) -> void:
	var in_use := PlayerColors.active()
	PlayerColors.use(set_number)
	# A step's call does not keep its maker alive: it is held here.
	var toys := Toy.new(Kit.new())
	for step in toys.ready_steps(PlayerLook.new(color, CarParts.NO_HAT, ANIMAL), false, false):
		step.run.call()
	PlayerColors.use(in_use)


## A toy takes its color from the set in use, so the set is switched here and put back before anything else can run.
static func _add_toys(view: SubViewport, set_number: int) -> void:
	var in_use := PlayerColors.active()
	PlayerColors.use(set_number)
	var toys := Toy.new(Kit.new())
	for color in PlayerColors.all().size():
		var toy := toys.make(PlayerLook.new(color, CarParts.NO_HAT, ANIMAL))
		toy.name = "Toy%d" % color
		var x := (color % COLUMNS - (COLUMNS - 1) / 2.0) * COLUMN_STEP
		toy.position = Vector3(x, 0, BACK_ROW if color < COLUMNS else FRONT_ROW)
		view.add_child(toy)
	PlayerColors.use(in_use)


static func _ground(node_name: String, color: Color, at: Vector3, size: Vector2) -> MeshInstance3D:
	if not _paints.has(color):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = 1.0
		_paints[color] = paint
	var plane := PlaneMesh.new()
	plane.size = size
	plane.material = _paints[color]
	var out := MeshInstance3D.new()
	out.name = node_name
	out.mesh = plane
	out.position = at
	return out


static func _camera() -> Camera3D:
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = VIEW_HIGH
	var basis := Basis(Vector3.RIGHT, -deg_to_rad(VIEW_TILT_DEG))
	camera.transform = Transform3D(basis, VIEW_AT + basis.z * VIEW_FAR)
	return camera


static func _sun() -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Light.SUN_COLOR
	sun.light_energy = Light.SUN_ENERGY
	sun.shadow_enabled = false
	sun.basis = Basis.looking_at(Plants.SUN_WAY.normalized())
	return sun


static func _air() -> WorldEnvironment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Ground.LAWN
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Light.AIR_COLOR
	env.ambient_light_energy = Light.AIR_ENERGY
	var out := WorldEnvironment.new()
	out.name = "Air"
	out.environment = env
	return out
