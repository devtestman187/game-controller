## The picking page's card: the player's big head on a pale ground of their color, and their name under it.
extends Control

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## Share of the safe height: the strip at the card's foot for the player's name, which the head keeps above.
const NAME_HIGH := 0.13
## The head's share of the room over the name, so that a tall hat keeps clear of the frame.
const TOY_SHARE := 0.95
## The largest the head is painted, in heads' own sizes; it never shows larger.
const TOY_MOST_TIMES := 5
## How far the card's fill goes from the player's color to white.
const CARD_PALE := 0.75

var _area := Rect2()
var _card := Panel.new()
var _toy := TextureRect.new()
var _name := Parts.line("ToyName", "")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.name = "ToyCard"
	_toy.name = "Toy"
	_toy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_toy.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for node: Control in [_card, _toy, _name]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(node)


func place(rect: Rect2, area: Rect2) -> void:
	_area = area
	_card.position = rect.position
	_card.size = rect.size
	var over := Vector2(rect.size.x, rect.size.y - area.size.y * NAME_HIGH)
	var side := minf(minf(over.x, over.y) * TOY_SHARE, float(Heads.HeadPicture.SIDE * TOY_MOST_TIMES))
	_toy.size = Vector2(side, side)
	_toy.position = rect.position + (over - _toy.size) / 2.0
	_place_name()


func show_name(text: String) -> void:
	_name.text = text
	_place_name()


## The card's ground takes the look's color.
func show_ground(look: PlayerLook) -> void:
	var high := _area.size.y
	var fill := look.ink().lerp(Style.CARD, CARD_PALE)
	_card.add_theme_stylebox_override("panel", Parts.box(fill, Style.INK, Parts.edge_px(high), high))


## How many times a head's own size the big head is painted to be sharp.
func toy_times() -> int:
	return clampi(ceili(_toy.size.x / Heads.HeadPicture.SIDE), 1, TOY_MOST_TIMES)


func show_toy(texture: Texture2D) -> void:
	_toy.texture = texture


## As large as the strip is high, or smaller where the name is too wide for the card.
func _place_name() -> void:
	if not _area.has_area():
		return
	# Two frame widths stay free at the card's foot, so that no letter's tail touches the frame.
	var foot := 2.0 * Parts.edge_px(_area.size.y)
	# Whole, so that the label's height, rounded up, is no higher.
	var strip := floorf(_area.size.y * NAME_HIGH - foot)
	var font := _name.get_theme_font("font")
	var high_px := int(strip * Parts.MEASURE_PX / font.get_height(Parts.MEASURE_PX))
	var px := mini(high_px, Parts.name_px(_name.text, _card.size.x))
	_name.add_theme_font_size_override("font_size", px)
	_name.size = Vector2(_card.size.x, ceilf(font.get_height(px)))
	_name.position = Vector2(_card.position.x,
		_card.get_rect().end.y - foot - _name.size.y - maxf(strip - _name.size.y, 0.0) / 2.0)
