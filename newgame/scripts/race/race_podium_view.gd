## Shows the Rally's ending over the party's race page. It builds the podium ahead, one step a picture, once a car is
## home; while the host's ending clock runs it takes the camera to the whale and back, brings the evening, hides the
## race's cars and overlay and takes the skipping press. Afterwards nothing of it is left. It only reads the clock.
extends Node

## The first firework opens: the page's sound belongs here.
signal burst

const RallyPage := preload("res://scripts/party/screens/rally_page.gd")
const Clock := preload("res://scripts/race/race_podium_clock.gd")
const Stage := preload("res://scripts/race/race_podium.gd")
const SkyShow := preload("res://scripts/race/race_podium_sky.gd")
const Cast := preload("res://scripts/race/race_podium_cast.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const Evening := preload("res://scripts/shape/shape_evening.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")

const FOV := 30.0
## The pond's camera: how far down it looks, how far off it stands and what it looks at, in the fountain's units.
const TILT_RAD := deg_to_rad(8.0)
const AWAY := 24.5
const LOOK_AT := Vector3(0, 6.0, 0)
const GO_S := 1.0
const BACK_FROM_S := 5.0
const BURST_S := 2.1
## The evening's light comes from the front, so that faces and numbers are lit.
const FRONT_LIGHT := Vector3(0.35, -0.75, -0.65)
## The air is this much brighter than the Shape Race's evening, so that the town and trees round the pool still show.
const AIR_MORE := 1.45
## And what stands on the podium is this much brighter again than the Shape Race's toy.
const TOY_BRIGHT := 1.25

var stage: Stage
var camera: Camera3D
var showing := false

var _page: RallyPage
var _clock: Clock
var _sky: SkyShow
var _evening: Evening
var _sun: DirectionalLight3D
var _env: Environment
var _sun_day: Basis
var _race_camera: Camera3D
var _hidden: Array[Node] = []
var _session: RaceSession
var _burst_sent := false


func _init(page: RallyPage) -> void:
	name = "PodiumView"
	_page = page


## Asked in every stepped picture of the host, after the page has drawn the race.
func follow() -> void:
	var race := _page.race_now()
	if race == null or race != _session:
		_end()
		_drop()
		_session = race
		if race == null:
			return
	var clock := _page.clock_now()
	if clock != null and not clock.over() and _scene() != null:
		_clock = clock
		if not showing:
			_begin()
		_pose()
	elif showing:
		_end()
		_drop()
	elif clock == null and _anyone_home():
		_build_ahead()


func _exit_tree() -> void:
	_end()
	_drop()


func _scene() -> Node3D:
	var whole: Node3D = _page.view if _page.view != null else _page.world
	return whole if whole != null and whole.find_child("Fountain", true, false) != null else null


func _anyone_home() -> bool:
	return _session.sim.cars.values().any(func(car: Object) -> bool: return car.get("finished"))


func _humans() -> Array[String]:
	var out: Array[String] = []
	for player in _session.players:
		out.append(player.id)
	return out


func _build_ahead() -> void:
	var scene := _scene()
	if scene == null:
		return
	if stage == null:
		var ids: Array[String] = []
		ids.assign(_session.sim.cars.keys())
		var standing := Cast.who(ids, _humans()).size()
		stage = Stage.new(Cars.looks_for(ids, _session.players), clampi(standing, 2, 3))
		stage.visible = false
		scene.find_child("Fountain", true, false).add_child(stage)
	else:
		stage.step()


func _begin() -> void:
	showing = true
	_burst_sent = false
	var scene := _scene()
	if stage == null:
		_build_ahead()
	stage.arrange(Cast.who(_session.places(), _humans()))
	stage.visible = true
	_race_camera = scene.get_viewport().get_camera_3d()
	camera = Camera3D.new()
	camera.near = 1.0
	camera.far = 600.0
	add_child(camera)
	camera.make_current()
	var inks: Array[Color] = []
	var ids := Cast.who(_session.places(), _humans())
	for look in Cars.looks_for(ids.slice(0, 3), _session.players):
		inks.append(look.ink())
	_sky = SkyShow.new(FOV, inks)
	camera.add_child(_sky)
	_sun = scene.find_children("*", "DirectionalLight3D", true, false)[0]
	_env = (scene.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	_sun_day = _sun.basis
	_evening = Evening.new(_sun, _env, Evening.adds_light(_sun), Evening.matches_added(_sun))
	_hide(scene)


# The cars, what they threw up, the race's own whale and water, and the overlay.
func _hide(scene: Node3D) -> void:
	var fountain := scene.find_child("Fountain", true, false)
	var out: Array[Node] = []
	for child in scene.get_children():
		if child is Node3D and not child is Light3D and not child is Camera3D and not child.is_ancestor_of(fountain):
			out.append(child)
	for part: String in ["Whale", "Drops", "Rings"]:
		out.append(fountain.get_node(part))
	out.append_array([_page.hud if _page.hud != null else _page.race_hud, _page.away])
	for node in out:
		if node != null and node.get("visible"):
			_hidden.append(node)
	_keep_hidden()


func _keep_hidden() -> void:
	for node in _hidden:
		node.set("visible", false)


func _pose() -> void:
	var t := _clock.at_ms / 1000.0
	var size := camera.get_viewport().get_visible_rect().size
	_keep_hidden()
	var dark := _evening.apply(t)
	_env.ambient_light_energy *= lerpf(1.0, AIR_MORE, dark)
	var front := Basis.looking_at(FRONT_LIGHT.normalized())
	_sun.basis = _sun_day.orthonormalized().slerp(front, dark)
	stage.paint.albedo_color = Color.WHITE.lerp(_evening.lift().linear_to_srgb() * TOY_BRIGHT, dark)
	stage.pose(t)
	var there := smoothstep(0.0, GO_S, t) - smoothstep(BACK_FROM_S, _clock.length_ms / 1000.0, t)
	camera.transform = _race_camera.global_transform.interpolate_with(_pond(size), there)
	camera.fov = lerpf(_race_camera.fov, FOV, there)
	_sky.pose(t, size.x / size.y)
	_sky.visible = there > 0.4
	if t >= BURST_S and not _burst_sent:
		_burst_sent = true
		burst.emit()


func _pond(size: Vector2) -> Transform3D:
	var fountain := stage.get_parent() as Node3D
	var basis := Basis(Vector3.RIGHT, -TILT_RAD)
	# A screen narrower than 16:9 stands back so that the sides stay in.
	var far := AWAY * maxf(1.0, 16.0 / 9.0 * size.y / size.x)
	return Transform3D(basis, fountain.global_transform * LOOK_AT + basis.z * far)


# Puts the race's picture back as it was.
func _end() -> void:
	if not showing:
		return
	showing = false
	_evening.restore()
	_sun.basis = _sun_day
	for node in _hidden:
		if is_instance_valid(node):
			node.set("visible", true)
	_hidden.clear()
	if is_instance_valid(_race_camera):
		_race_camera.make_current()
	camera.get_parent().remove_child(camera)
	camera.queue_free()
	camera = null


func _drop() -> void:
	if is_instance_valid(stage):
		stage.get_parent().remove_child(stage)
		stage.queue_free()
	stage = null


## A press on the host's screen skips, as in the Shape Race's ending. Not under Pause, and the corner's is its own.
func _input(event: InputEvent) -> void:
	if not showing or _page.covered or _page.paused_now() or not _is_press(event):
		return
	var at: Variant = event.get("position")
	if at != null and _page.corner.visible and _page.corner.get_global_rect().has_point(at):
		return
	get_viewport().set_input_as_handled()
	_clock.press()


static func _is_press(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		return mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		return touch.pressed and not touch.long_press
	if event is InputEventJoypadButton:
		return (event as InputEventJoypadButton).pressed
	return event.is_action_pressed("ui_accept")
