## The players who are away, on the big screen: for each a gray head and "<name> is away" on a small card, side by side
## while there is room and then under each other. A page says where they flow and hands over the party's players; it
## writes only what changed, and whoever is back is gone at once.
extends Control

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Player := preload("res://scripts/party/party_player.gd")

const WORDS := "%s is away"
## The most that are shown, the most that play in a party.
const MOST := 4
## The text's size as a share of the safe height, over the TV's floor of 2.5% of the screen, and the least a phone
## held in one hand reads.
const TEXT_HIGH := 0.03
const TEXT_LEAST_PX := 14
## The room between two cards and from the screen's edge to the first, as a share of the safe height: two rows of them
## fit over the race's track on the smallest screen.
const GAP_HIGH := 0.004

## Changes made to what is on screen.
var writes := 0

var _cards: Array[Panel] = []
var _faces: Array[TextureRect] = []
var _lines: Array[Label] = []
## Who is on each card now; seat 0 for a card that is not shown.
var _seats := PackedInt32Array()
var _names := PackedStringArray()
var _region := Rect2()
var _high := 0.0


func _init() -> void:
	name = "Away"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seats.resize(MOST)
	_names.resize(MOST)
	for i in MOST:
		_add_card(i)


## `region` is where the cards flow, from its top left corner; safe_high the safe height they are sized by.
func lay_out(region: Rect2, safe_high: float) -> void:
	if region == _region and safe_high == _high:
		return
	_region = region
	_high = safe_high
	var px := maxi(roundi(_high * TEXT_HIGH), TEXT_LEAST_PX)
	var box := Parts.box(Style.CARD, Style.INK, Parts.edge_px(_high), _high)
	for i in MOST:
		_cards[i].add_theme_stylebox_override("panel", box)
		_lines[i].add_theme_font_size_override("font_size", px)
	_arrange()
	writes += 1


## The margin from the edges of a region that starts at the safe area's own corner.
static func inside(area: Rect2, wide: float, high: float) -> Rect2:
	var gap := roundf(area.size.y * GAP_HIGH)
	return Rect2(area.position + Vector2(gap, gap), Vector2(wide - gap * 2.0, high))


func show_players(players: Array[Player]) -> void:
	var at := 0
	var changed := false
	for player in players:
		if not player.here and at < MOST:
			changed = _put(at, player.seat, player.name) or changed
			at += 1
	while at < MOST:
		changed = _put(at, 0, "") or changed
		at += 1
	if changed:
		_arrange()


func _add_card(index: int) -> void:
	var card := Panel.new()
	card.name = "Away%d" % index
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.visible = false
	var face := TextureRect.new()
	face.name = "AwayFace"
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := Parts.line("AwayName", "")
	card.add_child(face)
	card.add_child(line)
	add_child(card)
	_cards.append(card)
	_faces.append(face)
	_lines.append(line)


## True when this card had somebody else on it.
func _put(index: int, seat: int, called: String) -> bool:
	if _seats[index] == seat and _names[index] == called:
		return false
	_seats[index] = seat
	_names[index] = called
	_cards[index].visible = seat > 0
	if seat > 0:
		_faces[index].texture = Heads.of(seat, true)
		_lines[index].text = WORDS % called
	writes += 1
	return true


func _arrange() -> void:
	if _high == 0.0:
		return
	var gap := roundf(_high * GAP_HIGH)
	var at := _region.position
	for i in MOST:
		if _seats[i] == 0:
			continue
		var size := _size_card(i, gap)
		if at.x > _region.position.x and at.x + size.x > _region.end.x:
			at = Vector2(_region.position.x, at.y + size.y + gap)
		_cards[i].position = at
		at.x += size.x + gap * 2.0


## A card as high as its line of text, with the head at that height before it.
func _size_card(index: int, gap: float) -> Vector2:
	var line := _lines[index]
	var font := line.get_theme_font("font")
	var px := line.get_theme_font_size("font_size")
	var high := ceilf(font.get_height(px))
	var wide := ceilf(font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	_faces[index].position = Vector2(gap, 0.0)
	_faces[index].size = Vector2(high, high)
	line.position = Vector2(high + gap * 2.0, 0.0)
	line.size = Vector2(wide, high)
	var size := Vector2(line.position.x + wide + gap * 2.0, high)
	_cards[index].size = size
	return size
