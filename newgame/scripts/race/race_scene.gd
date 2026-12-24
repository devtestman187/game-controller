## The race page: the start card, the sliders, the race and the places. It only connects the parts: the session runs
## the race, the world and the HUD show it, race_input.gd reads the player and race_log.gd counts the pictures.
extends Node3D

## The start page's contract (scripts/start.gd): finished is sent when the places show. back_requested asks for the
## start page, from the start card's Back; the places card's Back goes to the start card.
signal finished
signal back_requested
## The start card's Sliders, which opens the panel.
signal sliders_requested

enum Phase { CARD, RACE, PLACES, SLIDERS }

const RaceFile := preload("res://scripts/race/race_file.gd")
const SlidersPanel := preload("res://scripts/race/race_sliders_panel.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")

const Flags := preload("res://scripts/flags.gd")
const Graphics := preload("res://scripts/graphics.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceInput := preload("res://scripts/race/race_input.gd")
const RaceWorld := preload("res://scripts/race/race_world.gd")
const Hud := preload("res://scripts/race/race_hud.gd")
const StartCard := preload("res://scripts/race/race_start_card.gd")
const PlacesCard := preload("res://scripts/race/race_places_card.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RaceLog := preload("res://scripts/race/race_log.gd")
const Device := preload("res://scripts/device.gd")
const Style := preload("res://scripts/style.gd")

var flags: Flags
## The graphics choices; set before the scene enters the tree, else the saved ones are read.
var graphics: Graphics
## Replaces the safe area (safe_area.gd) in tests.
var safe: Variant = null
## Replaces the TV test (device.gd) in tests.
var tv: Variant = null
var phase := Phase.CARD
## The race on the screen: the one waiting behind the start card, running, or just over.
var session: RaceSession
## While on, no time passes for the race; the picture goes on. A new race ends it.
var paused := false
var world: RaceWorld
var input := RaceInput.new()
var hud := Hud.new()
var start_card := StartCard.new()
var places_card := PlacesCard.new()
var sliders := SlidersPanel.new()
## The running race's own way out, for a phone with no system Back.
var back := Style.button("Back")
## The saved slider choices; set before the scene enters the tree to replace the player's file (tests).
var race_file: RaceFile
## The last started race's speed log, or null before the first.
var race_log: RaceLog
## The speed log's clock in microseconds; a test replaces it.
var clock: Callable = Time.get_ticks_usec

var _options := Options.new()


func _ready() -> void:
	if tv == null:
		tv = Device.is_tv()
	hud.tv = tv
	_add_pad_ok()
	if graphics == null:
		graphics = Graphics.new()
	graphics.use_flags(flags if flags != null else Flags.parse([]))
	graphics.apply(get_viewport())
	if race_file == null:
		race_file = RaceFile.new()
	_options = Sliders.load_from(race_file)
	world = RaceWorld.new()
	for part: Node in [world, hud, start_card, places_card, sliders, back]:
		add_child(part)
	# No focus: a remote's and the keys' arrows keep steering, and their OK cannot leave by accident.
	back.name = "BackFromRace"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_leave_race)
	start_card.offer_sliders(true)
	sliders_requested.connect(_open_sliders)
	sliders.picked.connect(_take_slider)
	sliders.reset_pressed.connect(_reset_sliders)
	sliders.back_pressed.connect(show_start)
	start_card.start_pressed.connect(start_race)
	start_card.sliders_pressed.connect(sliders_requested.emit)
	start_card.back_pressed.connect(back_requested.emit)
	places_card.again_pressed.connect(_again)
	places_card.back_pressed.connect(show_start)
	Input.joy_connection_changed.connect(_on_pad_changed)
	get_viewport().size_changed.connect(_layout)
	_layout()
	show_start()


func _exit_tree() -> void:
	Input.joy_connection_changed.disconnect(_on_pad_changed)
	get_viewport().size_changed.disconnect(_layout)
	if race_log != null:
		race_log.close()
	graphics.restore()


## What the next race is started with. On the start card it counts at once.
func use_options(options: Options) -> void:
	_options = options
	if phase == Phase.CARD:
		show_start()


## For the start page's Back (start.gd): true when this page used it, as the screen's own Back does: it closes the
## sliders, leaves a running race and goes from the places to the start card.
func go_back() -> bool:
	if phase == Phase.SLIDERS:
		show_start()
		return true
	if phase == Phase.RACE:
		_leave_race()
		return true
	if phase == Phase.PLACES:
		show_start()
		return true
	return false


## The start card over a new race that waits on its grid.
func show_start() -> void:
	_prepare()
	_show(Phase.CARD)
	start_card.open()


func start_race() -> void:
	print(session.start_line())
	if race_log != null:
		race_log.close()
	race_log = RaceLog.new(get_viewport(), graphics, clock)
	_show(Phase.RACE)
	advance(0.0)


## Moves the race on and shows it; after the last car or the hard stop, the places.
func advance(delta_s: float) -> void:
	if phase != Phase.RACE:
		return
	var held := input.steer()
	if not paused:
		session.advance(delta_s, held)
	world.update(session, delta_s)
	hud.refresh(session, held, delta_s)
	if session.race_over():
		_end()


func _process(delta: float) -> void:
	if phase != Phase.RACE:
		return
	var time_before := session.sim.time_s
	var countdown_before := session.countdown_left_s()
	var from := Time.get_ticks_usec()
	advance(delta)
	var took_ms := (Time.get_ticks_usec() - from) / 1000.0
	var stepped := session.sim.time_s != time_before or session.countdown_left_s() != countdown_before
	if phase == Phase.RACE:
		race_log.frame(took_ms if stepped else -1.0)


# Ahead of the GUI, which would otherwise keep the arrow keys for its focus.
func _input(event: InputEvent) -> void:
	if phase == Phase.RACE and not _presses_back(event):
		input.take(event, get_viewport().get_visible_rect().size.x)


# A press on Back is Back's alone and must not steer as well. Releases still pass, so that no steer stays held.
func _presses_back(event: InputEvent) -> bool:
	var touch := event as InputEventScreenTouch
	var click := event as InputEventMouseButton
	if touch != null:
		return touch.pressed and back.get_global_rect().has_point(touch.position)
	return click != null and click.pressed and back.get_global_rect().has_point(click.position)


func _leave_race() -> void:
	race_log.close()
	show_start()


func _notification(what: int) -> void:
	input.note(what)


func _on_pad_changed(device: int, connected: bool) -> void:
	if not connected:
		input.drop_device(device)


func _again() -> void:
	_prepare()
	start_race()


func _prepare() -> void:
	paused = false
	session = RaceSession.new(_options, randi())
	_show_picture()


## The settings that change only the picture: the camera's view and tilt, and the car size.
func _show_picture() -> void:
	world.set_camera_view(_options.camera_view, _options.camera_tilt_deg)
	world.set_car_scale(_options.car_size)
	world.update(session)


func _open_sliders() -> void:
	_show(Phase.SLIDERS)
	sliders.show_values(_options)
	sliders.open()


func _take_slider(row: int, index: int) -> void:
	Sliders.every()[row].put(_options, index)
	_keep_sliders()


## Every setting at its start value again, the laps too.
func _reset_sliders() -> void:
	_options = Options.new()
	_keep_sliders()


## A change is saved at once. The camera and the car size show at once; the rest counts from the next start.
func _keep_sliders() -> void:
	Sliders.save(_options, race_file)
	sliders.show_values(_options)
	_show_picture()


func _end() -> void:
	race_log.finish()
	places_card.show_places(session.places())
	_show(Phase.PLACES)
	places_card.open()
	finished.emit()


## Shows the parts of that phase. Whatever was held is let go, so that no press crosses from one to the next.
func _show(next: Phase) -> void:
	phase = next
	input.release_all()
	hud.visible = next == Phase.RACE
	back.visible = next == Phase.RACE and not tv
	start_card.visible = next == Phase.CARD
	places_card.visible = next == Phase.PLACES
	sliders.visible = next == Phase.SLIDERS


func _layout() -> void:
	var area := SafeArea.of(get_viewport(), safe)
	hud.lay_out(area)
	var corner := hud.back_rect()
	back.add_theme_font_size_override("font_size", roundi(area.size.y * Hud.TEXT_HIGH))
	back.position = corner.position
	back.size = corner.size
	start_card.lay_out(area)
	places_card.lay_out(area)
	sliders.lay_out(area)


## A TV remote or pad's OK can arrive as joypad button A, which the engine's own list may lack (as start.gd).
func _add_pad_ok() -> void:
	var ok := InputEventJoypadButton.new()
	ok.button_index = JOY_BUTTON_A
	ok.device = -1
	if not InputMap.action_has_event("ui_accept", ok):
		InputMap.action_add_event("ui_accept", ok)
