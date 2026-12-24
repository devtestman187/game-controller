## The big screen's Pause: a card over the dimmed game with who paused, "Keep playing", "Skip this game" and "End
## party", which asks first. Its shade takes every press and its buttons link only to each other, so nothing behind is
## reached. It asks for nothing itself and holds no rules: what it shows comes from the party.
extends Control

## Each with the turn that was on screen.
signal go_on_chosen(turn: int)
signal skip_chosen(turn: int)
signal end_chosen(turn: int)

const Style := preload("res://scripts/style.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")
const Hud := preload("res://scripts/hud.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const PartyNames := preload("res://scripts/party/party_names.gd")

const PAUSE := "Pause"
const PAUSED_BY := "%s paused"
const QUESTION := "End this party?"
## How much of the game behind the shade takes away, so that the card stands out.
const SHADE_ALPHA := 0.55
## The card: its width as a share of the safe width, its top and foot as shares of the safe height.
const CARD_WIDE := 0.6
const CARD_TOP := 0.02
const CARD_FOOT := 0.97
## Tops, heights and text sizes as shares of the safe height. The second and third buttons stand above the main one.
const FACE_TOP := 0.05
const FACE_HIGH := 0.2
const TITLE_TOP := 0.28
const TITLE_TEXT := 0.08
const UPPER_TOP := 0.44
const LOWER_TOP := 0.6
const SIDE_HIGH := 0.13
const SIDE_TEXT := 0.06

var refreshes := 0
## Changes made to what is on screen.
var writes := 0
var face := TextureRect.new()
var title := Parts.line("Title", "")
var card := Panel.new()
var keep := Parts.main_button("Keep", "Keep playing")
var skip := Parts.button("Skip", "Skip this game")
var end := Parts.button("End", "End party")
var yes := Parts.button("Yes", "Yes")
var no := Parts.main_button("No", "No")

var _shade := ColorRect.new()
var _faces: Dictionary[Color, Texture2D] = {}
var _host: HostPage
var _turn := 0
var _asking := false
## The focus links are due: on the first showing, and when a button came or went.
var _relink := true
var _area := Rect2()


func _init() -> void:
	_shade.name = "Shade"
	_shade.color = Color(Style.INK, SHADE_ALPHA)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	card.name = "PauseBox"
	face.name = "Face"
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for node: Control in [card, face, title, skip, end, keep, yes, no]:
		add_child(node)
	for node: Control in [face, yes, no]:
		node.visible = false
	keep.pressed.connect(keep_playing)
	skip.pressed.connect(func() -> void: skip_chosen.emit(_turn))
	end.pressed.connect(_ask_to_end.bind(true))
	no.pressed.connect(_ask_to_end.bind(false))
	yes.pressed.connect(func() -> void: end_chosen.emit(_turn))


## Once, in the tree and laid out, while the party waits. "Keep playing" has the focus.
func show_host(host: HostPage) -> void:
	_host = host
	host.stepped.connect(refresh)
	refresh()
	keep.grab_focus()


## Also what Back does.
func keep_playing() -> void:
	go_on_chosen.emit(_turn)


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	var high := area.size.y
	var wide := area.size.x * CARD_WIDE
	card.position = Vector2(area.get_center().x - wide / 2.0, area.position.y + high * CARD_TOP)
	card.size = Vector2(wide, high * (CARD_FOOT - CARD_TOP))
	card.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	var side := high * FACE_HIGH
	face.position = Vector2(area.get_center().x - side / 2.0, area.position.y + high * FACE_TOP)
	face.size = Vector2(side, side)
	# The longest name of wide letters has to fit inside the card.
	var longest := PAUSED_BY % "W".repeat(PartyNames.MAX_CHARS)
	var px := mini(int(high * TITLE_TEXT), Parts.name_px(longest, wide))
	Parts.place_line(title, area, TITLE_TOP, px, CARD_WIDE)
	Parts.place(keep, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(no, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(skip, _side_rect(area, UPPER_TOP), SIDE_TEXT, area)
	Parts.place(yes, _side_rect(area, UPPER_TOP), SIDE_TEXT, area)
	# Under "Yes", so that a second tap on "End party" does not answer the question.
	Parts.place(end, _side_rect(area, LOWER_TOP), SIDE_TEXT, area)


func refresh() -> void:
	if _host == null or not is_visible_in_tree():
		return
	var party: Party = _host.party_host.party
	# The step that goes on still reaches the page before it is closed.
	if not party.paused:
		return
	refreshes += 1
	_turn = party.turn
	_show()


func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host = null


func _ask_to_end(asking: bool) -> void:
	_asking = asking
	_show()
	(no if asking else keep).grab_focus()


func _show() -> void:
	var party: Party = _host.party_host.party
	var who: Player = party.player(party.paused_by)
	var words := QUESTION
	if not _asking:
		words = PAUSE if who == null else PAUSED_BY % who.name
	if title.text != words:
		title.text = words
		writes += 1
	if who != null:
		_paint_face(Kit.COLORS[who.seat - 1])
	_set_shown(face, not _asking and who != null)
	_set_shown(skip, not _asking and (party.phase == Party.Phase.CARD or party.phase == Party.Phase.GAME))
	_set_shown(end, not _asking)
	_set_shown(keep, not _asking)
	_set_shown(yes, _asking)
	_set_shown(no, _asking)
	if _relink:
		_relink = false
		_link_focus()


func _paint_face(color: Color) -> void:
	if not _faces.has(color):
		_faces[color] = Hud.face(color)
	if face.texture != _faces[color]:
		face.texture = _faces[color]
		writes += 1


func _set_shown(node: Control, shown: bool) -> void:
	if node.visible != shown:
		node.visible = shown
		_relink = true
		writes += 1


## Up and down go through the shown buttons and stop at the ends; Tab goes round them.
func _link_focus() -> void:
	var shown: Array[Button] = []
	for b: Button in [yes, skip, end, keep, no]:
		if b.visible:
			shown.append(b)
	for i in shown.size():
		var b := shown[i]
		b.focus_neighbor_left = NodePath(".")
		b.focus_neighbor_right = NodePath(".")
		b.focus_neighbor_top = b.get_path_to(shown[maxi(i - 1, 0)])
		b.focus_neighbor_bottom = b.get_path_to(shown[mini(i + 1, shown.size() - 1)])
		b.focus_next = b.get_path_to(shown[(i + 1) % shown.size()])
		b.focus_previous = b.get_path_to(shown[i - 1])
	writes += 1


static func _side_rect(area: Rect2, top: float) -> Rect2:
	var main := Parts.main_rect(area)
	var tall := maxf(area.size.y * SIDE_HIGH, SpeedLog.MIN_TOUCH_PX)
	return Rect2(main.position.x, area.position.y + area.size.y * top, main.size.x, tall)
