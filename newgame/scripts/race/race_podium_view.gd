## Shows the Rally's ending over the party's race page. Everything is built ahead of it, on the card or in the race
## (race_podium_ahead.gd); while the host's ending clock runs it takes the camera to the whale and back, brings the
## evening and the show light, hides the race's cars and overlay and takes the skipping press. Afterwards the race's
## picture is as before. It only reads the clock.
extends Node

## The first firework opens: the page's sound belongs here.
signal burst

const RallyPage := preload("res://scripts/party/screens/rally_page.gd")
const Clock := preload("res://scripts/race/race_podium_clock.gd")
const Stage := preload("res://scripts/race/race_podium.gd")
const Ahead := preload("res://scripts/race/race_podium_ahead.gd")
const SkyShow := preload("res://scripts/race/race_podium_sky.gd")
const Cast := preload("res://scripts/race/race_podium_cast.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const Evening := preload("res://scripts/shape/shape_evening.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")

const FOV := Ahead.FOV
## The last part of the count: nothing is drawn for the first time in it, so that "Go" does not stutter.
const QUIET_S := 0.5
## The pond's camera: how far down it looks, how far off it stands and what it looks at, in the fountain's units.
const TILT_RAD := deg_to_rad(8.0)
const AWAY := 25.6
const LOOK_AT := Vector3(0, 6.35, 0)
const GO_S := 1.0
const BACK_FROM_S := 5.0
const BURST_S := 2.1
## The fireworks and confetti show once the camera has gone this share of its way, and until it is that near again.
const SKY_FROM := 0.4
## The evening's light comes from the front, so that faces and numbers are lit.
const FRONT_LIGHT := Vector3(0.35, -0.75, -0.65)
## The air is this much brighter than the Shape Race's evening, so that the town and trees round the pool still show.
const AIR_MORE := 1.45

## Null until a race's first picture has been asked for.
var stage: Stage:
	get:
		return null if _ahead == null else _ahead.stage
var camera: Camera3D:
	get:
		return null if _ahead == null else _ahead.camera
var showing := false

var _page: RallyPage
var _clock: Clock
var _ahead: Ahead
var _evening: Evening
var _sun: DirectionalLight3D
var _env: Environment
var _sun_day: Basis
var _sun_front := Basis.looking_at(FRONT_LIGHT.normalized())
var _race_camera: Camera3D
var _hidden: Array[Node] = []
var _session: RaceSession
var _burst_sent := false
## What the get-ready card built of the ending, until the first picture takes it up.
var _given: Ahead
## The page came from a card that built the race: what that card had no room for waits until after "Go".
var _from_card := false
## The race's picture that was found to have a fountain.
var _with_fountain: Node3D


func _init(page: RallyPage, given: Ahead = null, from_card := false) -> void:
	name = "PodiumView"
	_page = page
	_given = given
	_from_card = from_card


## The pieces of the ending still to be built or first drawn; 0 before any.
func pieces_left() -> int:
	return 0 if _ahead == null else _ahead.left()


## The things of the ending drawn for the first time so far.
func drawn() -> int:
	return 0 if _ahead == null else _ahead.drawn


## Asked in every stepped picture of the host, after the page has drawn the race.
func follow() -> void:
	var race := _page.race_now()
	if _given != null and race != null:
		_take_up(race)
	if race == null or race != _session:
		_end()
		_drop()
		_session = race
		# The same picture may be planned anew for a track without one.
		_with_fountain = null
		if race == null:
			return
	var clock := _page.clock_now()
	if clock != null and not clock.over() and _scene() != null:
		_clock = clock
		if not showing:
			_begin()
		_pose()
	elif showing:
		# What was built stays, hidden, until the race goes.
		_end()
	elif clock == null:
		_build_ahead()


func _take_up(race: RaceSession) -> void:
	if _given.adopt(self, race):
		_ahead = _given
		_session = race
	else:
		_given.drop()
	_given = null


func _exit_tree() -> void:
	_end()
	_drop()
	if _given != null:
		_given.drop()
		_given = null


# The race's picture, once it has its fountain. In each race it is searched only until then: every picture asks.
func _scene() -> Node3D:
	var whole: Node3D = _page.view if _page.view != null else _page.world
	if whole != null and whole != _with_fountain:
		_with_fountain = whole if _has_fountain(whole) else null
	return _with_fountain if whole != null else null


func _has_fountain(whole: Node3D) -> bool:
	return whole.find_child("Fountain", true, false) != null


func _build_ahead() -> void:
	if _ahead != null and _ahead.left() == 0:
		return
	var scene := _scene()
	if scene == null:
		return
	if _ahead == null:
		_ahead = Ahead.new(self, scene, _session, FOV)
	var count_s := _session.countdown_left_s()
	if count_s > 0.0 and _from_card and _ahead.building():
		return
	_ahead.step(count_s <= 0.0 or count_s > QUIET_S)


func _begin() -> void:
	showing = true
	_burst_sent = false
	var scene := _scene()
	if _ahead == null:
		_build_ahead()
	_ahead.finish()
	var ids := Cast.who(_page.standing_now(), _session.player_ids())
	stage.arrange(ids)
	stage.visible = true
	var inks: Array[Color] = []
	for look in Cars.looks_for(ids.slice(0, 3), _session.players):
		inks.append(look.ink())
	_ahead.sky.recolor(inks)
	for node in _ahead.town_nodes:
		node.material_override = _ahead.town
	_race_camera = scene.get_viewport().get_camera_3d()
	camera.make_current()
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
	_sun.basis = _sun_day.orthonormalized().slerp(_sun_front, dark)
	stage.light(dark)
	_ahead.town.set_shader_parameter("show", dark)
	stage.pose(t)
	var there := smoothstep(0.0, GO_S, t) - smoothstep(BACK_FROM_S, _clock.length_ms / 1000.0, t)
	camera.transform = _race_camera.global_transform.interpolate_with(_pond(size), there)
	camera.fov = lerpf(_race_camera.fov, FOV, there)
	_ahead.trim_trees(camera)
	_ahead.sky.visible = there > SKY_FROM
	if _ahead.sky.visible:
		_ahead.sky.pose(t, size.x / size.y)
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
	if is_instance_valid(stage):
		stage.visible = false
	_ahead.sky.visible = false
	_ahead.restore_trees()
	for node in _ahead.town_nodes:
		if is_instance_valid(node):
			node.material_override = null


func _drop() -> void:
	if _ahead != null:
		_ahead.drop()
	_ahead = null


## A press on the host's screen skips, as in the Shape Race's ending. Not under Pause, and the corner's is its own. A
## pad's Start asks for Pause; its other buttons skip.
func _input(event: InputEvent) -> void:
	if not showing or not _page.in_game() or _page.covered or _page.paused_now() or not _is_press(event):
		return
	var pad := event as InputEventJoypadButton
	if pad != null and pad.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		_page.pause.emit()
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
