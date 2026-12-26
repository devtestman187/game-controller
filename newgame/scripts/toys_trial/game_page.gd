## The animal toys in the two games' own cameras at the size they have on a phone (956x440), and the same pictures
## twice as large below: working toys on Shape Race's board seen from straight above, and drivers in their cars as
## Rally's camera sees them, each beside today's bear.
extends RefCounted

const Stand := preload("res://scripts/toys_trial/stand.gd")
const AnimalToy := preload("res://scripts/toys/animal_toy.gd")
const WorkerToy := preload("res://scripts/shape/worker_toy.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const ShapeView := preload("res://scripts/shape/shape_view.gd")
const Light := preload("res://scripts/speed_view.gd")
const RaceCamera := preload("res://scripts/race/race_camera.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Today := preload("res://scripts/shape/worker_faces.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Drivers := preload("res://scripts/toys_trial/drivers.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const PHONE := Vector2i(956, 440)
## The toys shown: animal, face, hat and color number. The first is today's bear, not an animal toy.
const SHOWN: Array[Array] = [["bear", "smile", "ears", 0], ["elephant", "smile", "", 3], ["frog", "smile", "", 2],
	["elephant", "angel", "bow", 1], ["frog", "cool", "cap", 5]]
## How far apart the toys stand on the board, in field units, and the cars in Rally, in world units.
const BOARD_APART := 14.0
const CARS_APART := 3.5
## The part of a phone's picture, in its pixels, that holds the toys in both games.
const MIDDLE := Rect2(188, 100, 580, 315)


static func make() -> SubViewport:
	var page := Stand.view(Vector2i(1920, 1080))
	# Without a camera the paper behind is not drawn.
	Stand.level_camera(page, 10.0)
	var views: Array[SubViewport] = [_board(), _road()]
	var names: Array[String] = ["Shape Race", "Rally"]
	for i in views.size():
		page.add_child(views[i])
		var x := 2.0 + i * (PHONE.x + 4)
		_show(page, views[i], Rect2(x, 40, PHONE.x, PHONE.y), Rect2(Vector2.ZERO, PHONE))
		# The middle of the same picture, larger.
		_show(page, views[i], Rect2(x, 540, PHONE.x, 520), MIDDLE)
		Stand.label(page, names[i] + " at phone size", Vector2(x + PHONE.x / 2.0, 20))
		Stand.label(page, names[i] + ", enlarged", Vector2(x + PHONE.x / 2.0, 515))
	return page


static func _show(page: Node, view: SubViewport, where: Rect2, part: Rect2) -> void:
	var cut := AtlasTexture.new()
	cut.atlas = view.get_texture()
	cut.region = part
	var out := TextureRect.new()
	out.texture = cut
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.position = where.position
	out.size = where.size
	page.add_child(out)


## Shape Race: its light and straight-down camera at the scale its layout has on the phone.
static func _board() -> SubViewport:
	var view := SubViewport.new()
	view.size = PHONE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var camera := ShapeView.stand_light(Light.new(), view, false)
	var layout := Layout.of(Vector2(PHONE), Rect2(Vector2.ZERO, Vector2(PHONE)))
	camera.size = PHONE.y / layout.px_per_unit
	camera.position = Vector3(0, ShapeView.CAMERA_HEIGHT, 0)
	camera.make_current()
	for i in SHOWN.size():
		_working_toy(view, i, Vector2((i - (SHOWN.size() - 1) / 2.0) * BOARD_APART, 5.0))
	return view


static func _working_toy(view: SubViewport, i: int, spot: Vector2) -> void:
	var toy: WorkerToy = WorkerToy.new()
	if i > 0:
		var animal := AnimalToy.new()
		animal.animal = SHOWN[i][0]
		animal.face_name = SHOWN[i][1]
		toy = animal
	view.add_child(toy)
	toy.room = Rect2(-200, -200, 400, 400)
	toy.configure(PlayerLook.new(SHOWN[i][3], SHOWN[i][2]))
	toy.stand_at(spot)
	var hand := Hand.new()
	hand.pointer = spot
	for step in 20:
		toy.pose(hand, PackedVector2Array(), 0.1)


## Rally: the drivers in their cars, seen from behind and above as the race's camera looks.
static func _road() -> SubViewport:
	var view := Stand.view(PHONE)
	var camera := Camera3D.new()
	camera.fov = RaceCamera.FOV_DEG
	var from := Vector3(0, RaceCamera.HEIGHT, RaceCamera.BACK)
	camera.transform = Transform3D(Basis.looking_at(Vector3(0, 0, -RaceCamera.LOOK_ON) - from), from)
	view.add_child(camera)
	camera.make_current()
	for i in SHOWN.size():
		var car := Drivers.car(PlayerLook.new(SHOWN[i][3], SHOWN[i][2]), SHOWN[i][0], SHOWN[i][1])
		car.position = Vector3((i - (SHOWN.size() - 1) / 2.0) * CARS_APART, 0, 0)
		view.add_child(car)
	return view
