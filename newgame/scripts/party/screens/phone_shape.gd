## The phone's hand in a Shape Race: the stick, Grab or Drop and, while a piece is held, the two Turns, with the
## sizes, places and stick choices of Shape Race alone, and above them this player's head in their color with their
## side. It tells the player page what the fingers hold, which sends it; the big screen decides what happens. Hidden,
## by Pause, by a lost line or by the next page, it lets every finger go.
extends Control

const Pad := preload("res://scripts/shape/shape_pad.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Touch := preload("res://scripts/shape/shape_touch.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const Settings := preload("res://scripts/party/screens/settings_gate.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Style := preload("res://scripts/style.gd")
const Teams := preload("res://scripts/party/party_teams.gd")
const PlayerPage := preload("res://scripts/join/player_page.gd")
const HandInput := preload("res://scripts/join/hand_input.gd")
const Message := preload("res://scripts/join/message.gd")

const SIDE_WORDS: Array[String] = ["Left", "Right"]
## The least room between two buttons; Shape Race's own gap between the Turns is under it on a small phone.
const BUTTON_GAP_PX := 8.0
## The card: its word's size as a share of the safe height, its height per word, its least width per height, and the
## frame in the player's color as a share of its height.
const SIDE_TEXT := 0.06
const CARD_HIGH_PER_TEXT := 1.9
const CARD_SHAPE := 3.2
const CARD_FRAME := 0.1

var pad := Pad.new()

var _player: PlayerPage
var _card := Panel.new()
var _head := TextureRect.new()
var _side := Parts.line("MySide", "")
var _view := Vector2.ZERO
var _safe := Rect2()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Takes no finger until it shows.
	pad.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(pad)
	_card.name = "MyCard"
	_head.name = "MyHead"
	_head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	for node: Control in [_card, _head, _side]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(node)
	visibility_changed.connect(_on_shown)


## Once: the page whose client says what the hand holds and which sends what the fingers do.
func setup(player: PlayerPage) -> void:
	_player = player
	player.client.hand_received.connect(refresh.unbind(1))


## The whole screen and its safe part; this control's top left is the screen's.
func lay_out(view: Vector2, safe: Rect2) -> void:
	_view = view
	_safe = safe
	size = view
	_place()


func refresh() -> void:
	if _player == null or not is_visible_in_tree():
		return
	var hand := _player.client.hand()
	pad.show_state(hand != null and hand.holding)
	_show_card(hand)
	# A finger on a Turn is let go with the piece.
	_say()


## The pad, a child, has taken the event before this.
func _input(_event: InputEvent) -> void:
	if is_visible_in_tree():
		_say()


func _say() -> void:
	var held := HandInput.GRAB if pad.touch.is_down(Touch.Role.GRAB) else 0
	if pad.touch.is_down(Touch.Role.TURN_CCW):
		held |= HandInput.TURN_LEFT
	if pad.touch.is_down(Touch.Role.TURN_CW):
		held |= HandInput.TURN_RIGHT
	_player.steer_hand(pad.touch.stick_value, held)


func _on_shown() -> void:
	var up := is_visible_in_tree()
	pad.process_mode = Node.PROCESS_MODE_INHERIT if up else Node.PROCESS_MODE_DISABLED
	if _player == null:
		return
	if up:
		# Read anew, as "Settings" may have changed the stick.
		_place()
	else:
		pad.touch.release_all()
		pad.keys.release_all()
		pad.show_state(false)
	_player.hold_hand(up)
	refresh()


func _place() -> void:
	if _safe.size.x <= 0.0:
		return
	var tuning := Tuning.from_text(GraphicsFile.new(Settings.default_tuning_path).read())
	pad.touch.floating = tuning.floating_stick
	var layout := Layout.of(_view, _safe, tuning.stick_size)
	var short := BUTTON_GAP_PX - (layout.turn_cw.position.x - layout.turn_ccw.end.x)
	layout.turn_ccw.position.x -= maxf(short, 0.0)
	pad.place(layout)
	_place_card(layout.clock)


## Where Shape Race alone has its clock, at the top.
func _place_card(clock: Rect2) -> void:
	var text := int(_safe.size.y * SIDE_TEXT)
	var high := maxf(clock.size.y, text * CARD_HIGH_PER_TEXT)
	var wide := maxf(clock.size.x, high * CARD_SHAPE)
	_card.position = Vector2(clock.get_center().x - wide / 2.0, clock.position.y)
	_card.size = Vector2(wide, high)
	_side.add_theme_font_size_override("font_size", text)


func _show_card(hand: Message) -> void:
	var looks := _player.client.looks()
	var look := Heads.own(looks, _player.client.seat())
	var frame := maxi(roundi(_card.size.y * CARD_FRAME), 2)
	_card.add_theme_stylebox_override("panel", Parts.box(Style.CARD, look.ink(), frame, _safe.size.y))
	_head.texture = Heads.for_look(look)
	var side := _side_of(hand, looks)
	_side.visible = side != Teams.NO_SIDE
	_side.text = SIDE_WORDS[side] if _side.visible else ""
	var inner := _card.size.y - frame * 2.0
	var half := _card.size.x / 2.0
	# The head in the card's left half and the word in its right; alone, the head in the middle.
	var head_at := (half - inner) / 2.0 if _side.visible else half - inner / 2.0
	_head.position = _card.position + Vector2(head_at, frame)
	_head.size = Vector2(inner, inner)
	_side.position = _card.position + Vector2(half - frame, frame)
	_side.size = Vector2(half, inner)
	_side.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## The hand's side, or the one picked until the hand is told; none when everybody is on one board.
func _side_of(hand: Message, looks: Message) -> int:
	var picks := "" if looks == null else looks.picks
	if picks.contains(str(Teams.LEFT)) and not picks.contains(str(Teams.RIGHT)):
		return Teams.NO_SIDE
	if hand != null:
		return hand.side
	var mark := "" if looks == null else picks.substr(looks.color, 1)
	return int(mark) if mark.is_valid_int() else Teams.NO_SIDE
