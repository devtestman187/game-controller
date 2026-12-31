## Pause, on the big screen and on a phone: a card with who paused, "Keep playing", "Skip this game" and "End party",
## which asks first. The big screen dims the game behind it; its shade takes every press and its buttons link only to
## each other, so nothing behind is reached. It asks for nothing itself and holds no rules: what it shows comes from the
## party, or on a phone from the party's last message.
extends Control

## Each with the turn that was on screen.
signal go_on_chosen(turn: int)
signal skip_chosen(turn: int)
signal end_chosen(turn: int)

const Style := preload("res://scripts/style.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const PartyNames := preload("res://scripts/party/party_names.gd")
const Message := preload("res://scripts/join/message.gd")
const StickLatch := preload("res://scripts/stick_latch.gd")
const MusicRow := preload("res://scripts/party/screens/music_row.gd")
const Result := preload("res://scripts/party/party_result.gd")

const PAUSE := "Pause"
const PAUSED_BY := "%s paused"
const QUESTION := "End this party?"
## How much of the game behind the shade takes away, so that the card stands out.
const SHADE_ALPHA := 0.55
## The card: its width as a share of the safe width; its foot, and the room above the first thing on it, as shares of
## the safe height.
const CARD_WIDE := 0.6
const CARD_PAD := 0.03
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
## How far the face and title move down on a phone that only sees who paused, so that they stand mid-screen.
const ALONE_DROP := 0.17
## While a game runs, its music row stands over the second buttons, and the face and title make room for it.
const ROW_FACE_TOP := 0.02
const ROW_FACE_HIGH := 0.13
const ROW_TITLE_TOP := 0.16
const ROW_TOP := 0.28
const ROW_WIDE := 0.56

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
## The running game's music; null over any other page, and on a joined phone.
var music: MusicRow

var _shade := ColorRect.new()
var _host: HostPage
var _turn := 0
var _asking := false
## Whether "End this party?" stands instead of the pause.
var questioning: bool:
	get:
		return _asking
## The focus links are due: on the first showing, and when a button came or went.
var _relink := true
var _area := Rect2()
## What is shown: who paused ("" for nobody), their head, and which buttons this screen has.
var _who := ""
var _head: Texture2D
var _may_keep := true
var _may_skip := true
var _may_end := true
var _latch := StickLatch.new()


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
	visibility_changed.connect(_on_shown)
	_latch.follow(self)


func _input(event: InputEvent) -> void:
	_latch.hold_back(event, self)


## Once, in the tree and laid out, while the party waits. "Keep playing" has the focus.
func show_host(host: HostPage) -> void:
	_host = host
	host.stepped.connect(refresh)
	_add_music(host.party_host.party)
	refresh()
	keep.grab_focus()


func _add_music(party: Party) -> void:
	# Only while a game runs: the results' card has no room for it, nor has the pause the party made itself, whose
	# away heads stand over the card.
	if party.phase != Party.Phase.GAME or party.paused_by == Party.NOBODY:
		return
	music = MusicRow.new("shape" if party.kind() == Result.Game.SHAPE_RACE else "rally")
	add_child(music)
	_relink = true
	# Laid out again, now with the row.
	var area := _area
	_area = Rect2()
	lay_out(area)


## A phone's page from the party's last message. `may_go_on`: this phone leads or paused. `head` is the pauser's, or null
## where the phone does not know it: the message has no seat. A phone has nothing behind to dim.
func show_told(told: Message, may_go_on: bool, head: Texture2D) -> void:
	var kept := _may_keep
	refreshes += 1
	_shade.visible = false
	_turn = told.turn
	_who = PartyNames.from_wire(told.who)
	_head = head
	_may_keep = may_go_on
	_may_skip = told.lead and told.phase in ["teams", "card", "game"]
	_may_end = told.lead
	_asking = _asking and _may_end
	_show()
	if not kept and _may_keep:
		_on_shown()


## A phone's page once the party goes on: the next Pause starts without the question.
func close() -> void:
	_asking = false


## A system Back, on a phone or the big screen: "No" to the question, else "Keep playing" where it has that.
func back() -> void:
	if _asking:
		_ask_to_end(false)
	elif keep.visible:
		keep_playing()


func keep_playing() -> void:
	go_on_chosen.emit(_turn)


func lay_out(area: Rect2) -> void:
	if area == _area:
		return
	_area = area
	var high := area.size.y
	card.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	Parts.place(keep, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(no, Parts.main_rect(area), Parts.MAIN_TEXT, area)
	Parts.place(skip, _side_rect(area, UPPER_TOP), SIDE_TEXT, area)
	Parts.place(yes, _side_rect(area, UPPER_TOP), SIDE_TEXT, area)
	# Under "Yes", so that a second tap on "End party" does not answer the question.
	Parts.place(end, _side_rect(area, LOWER_TOP), SIDE_TEXT, area)
	_fit_card()


func refresh() -> void:
	if _host == null or not is_visible_in_tree():
		return
	var party: Party = _host.party_host.party
	# The step that goes on still reaches the page before it is closed.
	if not party.paused:
		return
	refreshes += 1
	_turn = party.turn
	var who: Player = party.player(party.paused_by)
	_who = "" if who == null else who.name
	_head = null if who == null else Heads.for_look(who.look, not who.here)
	_may_skip = party.phase in [Party.Phase.TEAMS, Party.Phase.CARD, Party.Phase.GAME]
	_show()


# The big screen's page takes its focus in show_host, after it is in place.
func _on_shown() -> void:
	# The big screen adds the page before its buttons are in the tree.
	if _host == null and is_visible_in_tree() and keep.is_inside_tree() and keep.visible:
		keep.grab_focus()


func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(refresh)
		_host = null


func _ask_to_end(asking: bool) -> void:
	_asking = asking
	_show()
	(no if asking else keep).grab_focus()


func _show() -> void:
	var words := QUESTION
	if not _asking:
		words = PAUSE if _who == "" else PAUSED_BY % _who
	if title.text != words:
		title.text = words
		writes += 1
	if _head != null:
		_paint_face(_head)
	_set_shown(face, not _asking and _head != null)
	_set_shown(skip, not _asking and _may_skip)
	_set_shown(end, not _asking and _may_end)
	_set_shown(keep, not _asking and _may_keep)
	_set_shown(yes, _asking)
	_set_shown(no, _asking)
	if music != null:
		_set_shown(music, not _asking)
	if _relink:
		_relink = false
		_link_focus()
		_fit_card()


## The card begins just above what it holds. Where "Skip this game" is not there, the face and the title move down to
## "End party", which stays under the question's "Yes"; with "Keep playing" alone they move further, and without any
## button the card holds just them, mid-screen.
func _fit_card() -> void:
	var high := _area.size.y
	var buttons := keep.visible or yes.visible
	var drop := 0.0
	if not (_asking or skip.visible):
		if end.visible:
			drop = LOWER_TOP - UPPER_TOP
		else:
			drop = LOWER_TOP - TITLE_TOP if keep.visible else ALONE_DROP
	var row := music != null and not _asking
	var side := high * (ROW_FACE_HIGH if row else FACE_HIGH)
	face.size = Vector2(side, side)
	var face_top := ROW_FACE_TOP if row else FACE_TOP
	face.position = Vector2(_area.get_center().x - side / 2.0, _area.position.y + high * (face_top + drop))
	var title_top := ROW_TITLE_TOP if row else TITLE_TOP
	var wide := _area.size.x * CARD_WIDE
	# The longest name of wide letters has to fit inside the card.
	var longest := PAUSED_BY % "W".repeat(PartyNames.MAX_CHARS)
	var px := mini(int(high * TITLE_TEXT), Parts.name_px(longest, wide))
	Parts.place_line(title, _area, title_top + drop, px, CARD_WIDE)
	if row:
		var row_wide := _area.size.x * ROW_WIDE
		var at := Vector2(_area.get_center().x - row_wide / 2.0, _area.position.y + high * (ROW_TOP + drop))
		music.lay_out(Rect2(at, Vector2(row_wide, _side_rect(_area, UPPER_TOP).size.y)), _area)
	var first := face.position.y if face.visible else title.position.y
	var top := first - high * CARD_PAD
	card.position = Vector2(_area.get_center().x - wide / 2.0, top)
	var bottom := _area.position.y + high * CARD_FOOT if buttons else title.position.y + title.size.y + high * CARD_PAD
	card.size = Vector2(wide, bottom - top)


func _paint_face(head: Texture2D) -> void:
	if face.texture != head:
		face.texture = head
		writes += 1


func _set_shown(node: Control, shown: bool) -> void:
	if node.visible != shown:
		node.visible = shown
		_relink = true
		writes += 1


## Up and down go through the shown buttons and stop at the ends; Tab goes round them.
func _link_focus() -> void:
	var shown: Array[Button] = []
	var row: Button = null if music == null or not music.visible else music.value
	for b: Button in [yes, row, skip, end, keep, no]:
		if b != null and b.visible:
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
