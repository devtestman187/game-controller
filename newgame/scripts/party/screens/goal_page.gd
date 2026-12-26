## The big screen's page before the first game: what the party is played for, on a plate over the town with the crown
## in its sky, "Go on" in the corner and "Pause". The party counts its time. It asks for nothing itself: the shell
## hears go_chosen and pause.
extends Control

## With the turn that was on screen.
signal go_chosen(turn: int)
## The corner button, or Back.
signal pause
## The town came onto the screen or left it, so the shell's paper has to make way or come back.
signal town_changed

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const TownBackdrop := preload("res://scripts/party/screens/town_backdrop.gd")
const Party := preload("res://scripts/party/party.gd")

const WORDS := "Build the tallest trophy tower!"
## Shares of the safe area: the words' size, the room around them, how far under the top the plate hangs, and its
## most width, which leaves the corner button free on both sides.
const WORDS_TEXT := 0.075
const PLATE_PAD := 0.014
const PLATE_TOP := 0.02
const PLATE_WIDE := 0.58

## Set before show_host: whether a finger can press this screen.
var finger := false
## Whether the town is on the screen behind this page.
var shows_town: bool:
	get:
		return _lawn.shows
var go_on := Parts.main_button("GoOn", "Go on")
var corner := Parts.button("PauseGoal", "Pause")
## Set while Pause is over the page: the page asks for nothing new.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			refresh()

var _host: HostPage
var _turn := 0
var _area := Rect2()
var _lawn := TownBackdrop.new()
var _plate := Panel.new()
var _title := Parts.line("Title", WORDS)


func _init() -> void:
	name = "GoalPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lawn.crowned = true
	_lawn.changed.connect(town_changed.emit)
	add_child(_lawn)
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	_plate.add_child(_title)
	go_on.pressed.connect(func() -> void: go_chosen.emit(_turn))
	add_child(go_on)
	for side: String in ["left", "right", "top", "bottom"]:
		go_on.set("focus_neighbor_" + side, NodePath("."))
	go_on.focus_next = NodePath(".")
	go_on.focus_previous = NodePath(".")
	# A finger's button only, so that a key's OK never pauses by chance.
	corner.focus_mode = Control.FOCUS_NONE
	corner.pressed.connect(pause.emit)
	add_child(corner)


## Once, in the tree and laid out. "Go on" has the focus.
func show_host(host: HostPage, town: TownGate) -> void:
	_host = host
	_lawn.attach(town)
	_lawn.show_over(true)
	corner.visible = finger
	host.stepped.connect(refresh)
	refresh()
	go_on.grab_focus()


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	_lawn.size = get_viewport_rect().size
	Parts.place(go_on, Parts.flat_rect(area), Parts.FLAT_TEXT, area)
	Parts.place(corner, Parts.corner_rect(area), Parts.CORNER_TEXT, area)
	_write_plate()
	refresh()


func refresh() -> void:
	if _host == null or covered:
		return
	var party: Party = _host.party_host.party
	# The step that leaves the goal still reaches the page before the shell closes it.
	if party.phase != Party.Phase.GOAL:
		return
	_turn = party.turn
	var view := get_viewport_rect().size
	_lawn.ask(TownGate.lots_of(party), _plate.position.y + _plate.size.y, view.y - go_on.position.y,
		TownGate.sides_of(_area, view.x))


func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host = null


func _write_plate() -> void:
	var high := _area.size.y
	var wide := _area.size.x * PLATE_WIDE
	var pad := high * PLATE_PAD
	_title.add_theme_font_size_override("font_size", mini(int(high * WORDS_TEXT), Parts.name_px(WORDS, wide)))
	Style.fit(_title)
	_title.position = Vector2(pad, pad)
	_plate.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	_plate.size = _title.size + Vector2(pad, pad) * 2.0
	_plate.position = Vector2(_area.get_center().x - _plate.size.x / 2.0, _area.position.y + high * PLATE_TOP)
