## The phone's lobby: "You're in!", this player's head in their seat's color with a tick once ready, framed as it opens
## the picking page, their name, which opens the name page, the ready button and, for the leader, Start. It shows the
## party's last message and asks through the client; it holds no rules. A hidden lobby is not refreshed, and only what
## changed is written.
extends Control

signal name_chosen
signal look_chosen

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const PlayerMark := preload("res://scripts/party/screens/player_mark.gd")
const TextCard := preload("res://scripts/party/screens/text_card.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")
const Names := preload("res://scripts/party/party_names.gd")

const YOURE_IN_WORDS := "You're in!"
const READY_WORDS := "Ready"
const NOT_READY_WORDS := "I'm ready"
## Shares of the safe height: the title's top and text, the head's top and side, the name's top, height and text, and
## the tick's side.
const TITLE_TOP := 0.04
const TITLE_TEXT := 0.1
const HEAD_TOP := 0.19
const HEAD_SIDE := 0.37
const NAME_TOP := 0.58
const NAME_HIGH := 0.14
const NAME_TEXT := 0.08
const TICK_SIDE := 0.16
## Share of the head's frame left free on each side, so that the frame does not touch the toy.
const HEAD_INSET := 0.06
## Shares of the safe width: the name's width, and the gap beside the head, the main button and the edge. The head and
## the name stand in a column at the left, so that the toy on the lot behind stays clear.
const NAME_WIDE := 0.26
const GAP := 0.02

## Set before adding to the tree; the lobby asks through it.
var client: JoinClient
var writes := 0
var refreshes := 0

var _turn := 0
var _ready_told := false
var _area := Rect2()
var _said := ""
var _title := Parts.line("YoureIn", YOURE_IN_WORDS)
var _mine := Parts.button("MyHead", "")
var _head := TextureRect.new()
var _tick := PlayerMark.new()
var _name := Parts.button("MyName", "")
var _go := Parts.main_button("ImReady", NOT_READY_WORDS)
var _start := Parts.button("Start", "Start")
var _card := TextCard.new(_title)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.name = "Head"
	_head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tick.name = "Tick"
	_tick.visible = false
	_tick.show_mark(PlayerMark.Mark.READY)
	_start.visible = false
	for node: Control in [_card, _title, _mine, _head, _tick, _name, _go, _start]:
		add_child(node)
	_mine.pressed.connect(look_chosen.emit)
	_name.pressed.connect(name_chosen.emit)
	_go.pressed.connect(_on_ready_pressed)
	_start.pressed.connect(_on_start_pressed)
	visibility_changed.connect(_on_shown)


## In this control's own coordinates.
func lay_out(area: Rect2) -> void:
	_area = area
	var high := area.size.y
	Parts.place_line(_title, area, TITLE_TOP, int(high * TITLE_TEXT))
	var side := high * HEAD_SIDE
	var at := Vector2(area.position.x + area.size.x * GAP, area.position.y + high * HEAD_TOP)
	_card.high = high
	Parts.place(_mine, Rect2(at, Vector2(side, side)), NAME_TEXT, area)
	_head.position = at + Vector2.ONE * side * HEAD_INSET
	_head.size = Vector2.ONE * side * (1.0 - HEAD_INSET * 2.0)
	var tick := high * TICK_SIDE
	_tick.position = Vector2(at.x + side + area.size.x * GAP, at.y + (side - tick) / 2.0)
	_tick.size = Vector2(tick, tick)
	Parts.place(_go, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	var main := Parts.main_rect(area)
	var left := main.end.x + area.size.x * GAP
	var start := Rect2(left, main.position.y, area.end.x - area.size.x * GAP - left, main.size.y)
	Parts.place(_start, start, Parts.MAIN_TEXT, area)
	_place_name()


## The name this phone said to the party, "" for none: the seat's number name then.
func show_name(text: String) -> void:
	_said = text
	_put_name()


func _put_name() -> void:
	var words := _said
	if words == "" and client != null:
		words = Names.nameless(client.seat())
	if _name.text == words:
		return
	_name.text = words
	writes += 1
	_place_name()


func refresh() -> void:
	if client == null or not is_visible_in_tree():
		return
	var told := client.party()
	var seat := client.seat()
	if told == null or seat < 1:
		return
	refreshes += 1
	_turn = told.turn
	_ready_told = told.ready
	_put_name()
	_show_head(Heads.for_look(Heads.own(client.looks(), seat)))
	_show_ready(told)
	_show_start(told)


func _on_shown() -> void:
	if is_visible_in_tree():
		refresh()
		_go.grab_focus()


func _show_head(texture: Texture2D) -> void:
	if _head.texture != texture:
		_head.texture = texture
		writes += 1


func _show_ready(told: Message) -> void:
	var words := READY_WORDS if told.ready else NOT_READY_WORDS
	if _go.text != words:
		_go.text = words
		_tick.visible = told.ready
		writes += 1


func _show_start(told: Message) -> void:
	if _start.visible != told.lead:
		_start.visible = told.lead
		writes += 1
	if _start.disabled == told.can_start:
		Parts.set_off(_start, not told.can_start)
		writes += 1


func _on_ready_pressed() -> void:
	client.ask("unready" if _ready_told else "ready", _turn)


func _on_start_pressed() -> void:
	client.ask("start", _turn)


## The longest name shrinks to fit its button.
func _place_name() -> void:
	if _area.size.y <= 0.0:
		return
	var size := Vector2(_area.size.x * NAME_WIDE, maxf(_area.size.y * NAME_HIGH, SpeedLog.MIN_TOUCH_PX))
	var at := Vector2(_area.position.x + _area.size.x * GAP, _area.position.y + _area.size.y * NAME_TOP)
	var px := mini(int(_area.size.y * NAME_TEXT), Parts.name_px(_name.text, size.x))
	Parts.place(_name, Rect2(at, size), float(px) / _area.size.y, _area)
