## The party race on the Host page: the "Rally" button while a phone is in, and the race screen over the page. It passes
## what the server hears and the time of each picture to the race (host_race.gd) and draws what the race says.
extends Control

const HostServer := preload("res://scripts/join/host_server.gd")
const HostView := preload("res://scripts/join/host_view.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const HostLaps := preload("res://scripts/join/host_laps.gd")
const Message := preload("res://scripts/join/message.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const Sliders := preload("res://scripts/race/race_sliders.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const Style := preload("res://scripts/style.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Device := preload("res://scripts/device.gd")
const RaceTimers := preload("res://scripts/race/race_timers.gd")

## Where Back and "Rally" stand side by side on the Host page, as shares of the safe width: two equal halves round
## the middle, with a gap a small finger cannot bridge.
const BACK_LEFT := 0.18
const RALLY_LEFT := 0.52
const PAIR_WIDE := 0.3
## A TV may cut this share of its screen off each edge.
const TV_EDGE_SHARE := 0.025

## For step(): no exact time is given, so the picture lasted its whole milliseconds.
const AS_WHOLE_MS := HostRace.AS_WHOLE_MS

## The button came or went, or the race screen opened or closed: the page lays out anew.
signal changed

var button := Style.button("Rally")
## The "Laps" row, offered whenever this device hosts and no race runs.
var laps := HostLaps.new()
## Whether this host has a touch screen; a test replaces it.
var has_touch: Callable = func() -> bool: return DisplayServer.is_touchscreen_available()
## Whether this host is a TV; a test replaces it.
var is_tv: Callable = Device.is_tv
var race: HostRace
## The picture choices of the race screen; set before the first race.
var graphics: Graphics
## The saved slider choices, as the race for one reads them; a test replaces it.
var race_file := RaceFile.new():
	set(value):
		race_file = value
		laps.use_file(value)
## The race screen's two parts; null while the Host page shows.
var view: PartyView
var hud: Hud
## The race's Back for a finger, in the corner of the race screen; null while the Host page shows.
var corner: Button
## True with --timers: the race screen then has a speed timer. Set before a race starts.
var timers := false
## The speed timer of the race screen; null with the switch off and while the Host page shows.
var speed: RaceTimers
## The timer's clock in microseconds; a test replaces it.
var clock: Callable = Time.get_ticks_usec

var _server: HostServer
var _page_view: HostView
## The seats that have their phone.
var _seats: Dictionary[int, bool] = {}
var _safe := Rect2()
## False once the server failed to start: nothing is offered then.
var _can_host := true


func _init(server: HostServer, page_view: HostView) -> void:
	_server = server
	_page_view = page_view
	race = HostRace.new(server.send_race)
	button.name = "Rally"
	button.visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(button)
	add_child(laps.button)
	laps.use_file(race_file)
	button.pressed.connect(start)
	_server.player_joined.connect(_on_joined)
	_server.player_gone.connect(_on_gone)
	_server.player_input.connect(_on_input)


func _exit_tree() -> void:
	_server.player_joined.disconnect(_on_joined)
	_server.player_gone.disconnect(_on_gone)
	_server.player_input.disconnect(_on_input)
	race.stop()
	_close_screen()


func racing() -> bool:
	return view != null


## A new race, from the button or from "Again". With no phone in, nothing changes.
func start() -> void:
	if not race.start(Sliders.load_from(race_file), randi()):
		return
	var opening := not racing()
	if opening:
		_open_screen()
	view.show_session(race.session)
	hud.refresh(race.session, 0.0)
	# A new race starts solid or faded as it stands, with nothing to slide from.
	hud.give_way(view.car_boxes, INF)
	_show_corner()
	_offer_again()
	if opening:
		_show_button()


## Back on the remote or the system's: true when it left the race screen.
func go_back() -> bool:
	if not racing():
		return false
	_leave()
	return true


## One picture, after the server's step: the race moves on, the phones are told and the screen shows it.
func step(delta_ms: int, exact_s := AS_WHOLE_MS) -> void:
	if speed != null:
		speed.start()
	race.step(delta_ms, exact_s)
	if racing():
		if speed != null:
			speed.done(RaceTimers.Part.RULES)
		var passed_s := HostRace.seconds_of(delta_ms, exact_s)
		view.keep_off = hud.ranking.covered()
		view.update(passed_s)
		hud.refresh(race.session, passed_s)
		hud.show_moods(view)
		hud.give_way(view.car_boxes, passed_s)
		if speed != null:
			speed.done(RaceTimers.Part.RANKING)
		_show_corner()
		_offer_again()


## Call after the page placed its Back, which makes room for the button here.
func lay_out(safe: Rect2, back: Button) -> void:
	_safe = safe
	if hud != null:
		hud.lay_out(safe)
		_place_corner()
	var edge := get_viewport_rect().size * TV_EDGE_SHARE if is_tv.call() else Vector2.ZERO
	laps.lay_out(safe, back.get_theme_font_size("font_size"), edge)
	if button.visible:
		back.size.x = safe.size.x * PAIR_WIDE
		back.position.x = safe.position.x + safe.size.x * BACK_LEFT
		button.add_theme_font_size_override("font_size", back.get_theme_font_size("font_size"))
		button.size = back.size
		button.position = Vector2(safe.position.x + safe.size.x * RALLY_LEFT, back.position.y)
	laps.link_focus([back, button], button if button.visible else back)


## Hosting did not start: there is no race to set up.
func cannot_host() -> void:
	_can_host = false
	laps.button.visible = false


## Puts a remote's focus on what the Host page offers now; the "Laps" row keeps it, so that a phone coming or going
## does not turn the host's next OK into a start. The places card chooses its own.
func choose(back: Button) -> void:
	if not racing() and not laps.button.has_focus():
		(button if button.visible else back).grab_focus()


func _open_screen() -> void:
	_page_view.visible = false
	graphics.apply(get_viewport())
	view = PartyView.new(graphics.shadows())
	if timers:
		speed = RaceTimers.new(get_viewport(), clock)
		view.speed = speed
	add_child(view)
	hud = Hud.new()
	add_child(hud)
	hud.lay_out(_safe)
	hud.again_pressed.connect(start)
	hud.back_pressed.connect(_leave)
	corner = Style.button("Back")
	corner.name = "BackFromRace"
	# As the race for one has it: a finger's button, so a key's OK never leaves the race by chance.
	corner.focus_mode = Control.FOCUS_NONE
	corner.pressed.connect(_leave)
	add_child(corner)
	_place_corner()


func _close_screen() -> void:
	if racing():
		graphics.restore()
	if speed != null:
		speed.close()
		speed = null
	for part: Node in [view, hud, corner]:
		if part != null:
			remove_child(part)
			part.queue_free()
	view = null
	hud = null
	corner = null


func _place_corner() -> void:
	var rect := Hud.back_rect(_safe, race.session.sim.track)
	corner.add_theme_font_size_override("font_size", roundi(_safe.size.y * RaceHud.TEXT_HIGH))
	corner.position = rect.position
	corner.size = rect.size
	hud.keep_clear(rect if not is_tv.call() and has_touch.call() else Rect2())


# A TV has no finger to press it, and the places card has its own Back.
func _show_corner() -> void:
	corner.visible = not is_tv.call() and has_touch.call() and not hud.card.visible


func _leave() -> void:
	race.stop()
	_close_screen()
	_page_view.visible = true
	_show_button()


func _show_button() -> void:
	button.visible = not racing() and not _seats.is_empty()
	laps.button.visible = _can_host and not racing()
	changed.emit()


func _phones_changed() -> void:
	if not racing() and button.visible == _seats.is_empty():
		_show_button()
	_offer_again()


## Again needs a phone in the race; while none is, the places card greys it out.
func _offer_again() -> void:
	if racing():
		hud.card.offer_again(not _seats.is_empty())


func _on_joined(seat: int) -> void:
	race.joined(seat, _server.player_of(seat))
	_seats[seat] = true
	_phones_changed()


func _on_gone(seat: int) -> void:
	race.gone(seat)
	_seats.erase(seat)
	_phones_changed()


func _on_input(seat: int, message: Message) -> void:
	race.input(seat, message.x)
