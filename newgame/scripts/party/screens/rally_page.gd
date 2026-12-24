## The party's race on the big screen: the race picture, and a finger's "Pause" in the corner. It moves in the game
## while the race does, and stands still while the party waits and under the results. It holds no rules.
extends Control

## The corner button, or Back.
signal pause

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Picture := preload("res://scripts/race/race_party_picture.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const Graphics := preload("res://scripts/graphics.gd")

## The corner button's least width as a share of the safe height: its word with clear space on both sides.
const PAUSE_WIDE := 0.23

## Set before show_host: the picture choices, and whether a finger can press this screen. A TV has no finger.
var graphics: Graphics
var finger := false

var view: PartyView:
	get:
		return _picture.view
var hud: Hud:
	get:
		return _picture.hud
var corner := Parts.button("PauseRace", "Pause")

var _picture := Picture.new(self)
var _host: HostPage
var _area := Rect2()
## The phase of the last picture, so that the one in which the race ended is still drawn.
var _phase := Party.Phase.GAME


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A finger's button only, so that a key's OK never pauses by chance.
	corner.focus_mode = Control.FOCUS_NONE
	corner.pressed.connect(pause.emit)


## Once, in the tree and laid out, while the party has a race.
func show_host(host: HostPage) -> void:
	_host = host
	graphics.apply(get_viewport())
	_picture.open(_area)
	hud.places_card = false
	_picture.show_session(host.party_host.race.session)
	add_child(corner)
	corner.visible = finger
	_place_corner()
	host.stepped.connect(_draw_picture)


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	if _host != null:
		hud.lay_out(area)
		_place_corner()


func _exit_tree() -> void:
	if _host == null:
		return
	_host.stepped.disconnect(_draw_picture)
	_host = null
	_picture.close()
	graphics.restore()


func _draw_picture() -> void:
	# The step that closes the page still reaches it: the signal's list was taken before it left.
	if _host == null:
		return
	var race := _host.party_host.race
	if race.session == null:
		return
	var phase: Party.Phase = _host.party_host.party.phase
	var ran := phase == Party.Phase.GAME or _phase == Party.Phase.GAME
	_phase = phase
	if ran and not race.paused:
		_picture.draw(race.session, _host.passed_s)


func _place_corner() -> void:
	_picture.place_corner(corner, _area, _host.party_host.race.session, finger)
	# "Pause" needs more room than a wide board's corner gives: it grows to the left, and the ranking stays clear.
	var right := corner.position.x + corner.size.x
	corner.size.x = maxf(corner.size.x, _area.size.y * PAUSE_WIDE)
	corner.position.x = right - corner.size.x
	hud.keep_clear(Rect2(corner.position, corner.size) if finger else Rect2())
	Parts.frame(corner, _area.size.y)
