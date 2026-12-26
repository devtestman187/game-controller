## One player on the teams page: their head with the name under it and the lobby's tick when ready, gray while away.
## Made once and then only told what changed; it goes where the page says, in a hop when that is the other board.
extends Control

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Mark := preload("res://scripts/party/screens/player_mark.gd")
const Player := preload("res://scripts/party/party_player.gd")

## The head is painted this many times the small picture, as it is shown large.
const TIMES := 2
## The name card's height in text sizes, and the room at the sides of the words in text sizes.
const CARD_HIGH := 1.5
const CARD_PAD := 0.3
## The tick's disc and the tick on it, as shares of the head's side and of the disc.
const DISC := 0.42
const TICK := 0.7
## How long a head takes to its new place, short enough not to make a child wait; how high a hop goes, as a share of
## the safe height; and how much larger the head is at the top of it.
const MOVE_S := 0.3
const HOP_HIGH := 0.12
const HOP_GROWTH := 0.15
## Sums of picture times are not exact.
const SLACK_S := 0.001

## The player on it now: an empty name and no hat before the first.
var _called := ""
var _color := -1
var _hat := ""
var _animal := ""
var _face_name := ""
var _away := false
var _ready_shown := false
var _face := TextureRect.new()
var _card := Panel.new()
var _name: Label
var _disc := Panel.new()
var _tick := Mark.new()
## The board it stands on; -1 before it has a place.
var _side := -1
var _from := Vector2.ZERO
var _to := Vector2.ZERO
## Time since it set off; MOVE_S when it stands.
var _moved_s := MOVE_S
var _hop_px := 0.0


func _init(seat: int) -> void:
	name = "Head%d" % seat
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_face.name = "Face"
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	_name = Parts.line("Name", "")
	_card.add_child(_name)
	_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_disc.name = "Tick"
	_disc.visible = false
	add_child(_disc)
	_tick.show_mark(Mark.Mark.READY)
	_disc.add_child(_tick)


## True when anything on it changed; the page then lays it out again.
func show_player(player: Player) -> bool:
	var away := not player.here
	var same := visible and player.name == _called and player.look.color == _color and player.look.hat == _hat \
			and player.look.animal == _animal and player.look.face == _face_name
	if same and away == _away and player.ready == _ready_shown:
		return false
	_called = player.name
	_color = player.look.color
	_hat = player.look.hat
	_animal = player.look.animal
	_face_name = player.look.face
	_away = away
	_ready_shown = player.ready
	_face.texture = Heads.for_look(player.look, away, TIMES)
	_name.text = player.name
	_disc.visible = player.ready
	visible = true
	return true


## Its place on the board `side`. A head that has none yet, or `at_once`, is there; else it goes there, over to the
## other board in a hop.
func stand(spot: Vector2, side: int, high: float, at_once: bool) -> void:
	if at_once or _side == -1:
		_to = spot
		_moved_s = MOVE_S
		_land()
	elif spot != _to or side != _side:
		_from = position
		_to = spot
		_hop_px = high * HOP_HIGH if side != _side else 0.0
		_moved_s = 0.0
		# A hopping head passes over the ones standing.
		z_index = 1 if _hop_px > 0.0 else 0
	_side = side


func advance(delta_s: float) -> void:
	if _moved_s >= MOVE_S:
		return
	_moved_s += delta_s
	if _moved_s >= MOVE_S - SLACK_S:
		_moved_s = MOVE_S
		_land()
		return
	var share := _moved_s / MOVE_S
	var arc := sin(PI * share) if _hop_px > 0.0 else 0.0
	position = _from.lerp(_to, smoothstep(0.0, 1.0, share)) + Vector2(0.0, -_hop_px * arc)
	pivot_offset = size / 2.0
	scale = Vector2.ONE * (1.0 + HOP_GROWTH * arc)


## Whoever has left the party has no place any more.
func leave() -> void:
	visible = false
	_side = -1


## `slot` is the room for this head, `name_px` the names' one size, `high` the safe height.
func size_to(slot: Vector2, name_px: int, high: float) -> void:
	size = slot
	_name.add_theme_font_size_override("font_size", name_px)
	Style.fit(_name)
	var card_high := name_px * CARD_HIGH
	var side := floorf(minf(slot.y - card_high, slot.x))
	_face.position = Vector2((slot.x - side) / 2.0, 0.0)
	_face.size = Vector2(side, side)
	_card.add_theme_stylebox_override("panel", Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high))
	_card.size = Vector2(_name.size.x + name_px * CARD_PAD * 2.0, card_high)
	_card.position = Vector2((slot.x - _card.size.x) / 2.0, side)
	_name.position = (_card.size - _name.size) / 2.0
	var disc := side * DISC
	var round_box := Parts.box(Style.CARD, Style.INK, Parts.edge_px(high), high)
	round_box.set_corner_radius_all(ceili(disc / 2.0))
	_disc.add_theme_stylebox_override("panel", round_box)
	_disc.size = Vector2(disc, disc)
	_disc.position = _face.position + Vector2(side - disc * 0.8, 0.0)
	_tick.size = Vector2.ONE * disc * TICK
	_tick.position = (_disc.size - _tick.size) / 2.0


func _land() -> void:
	position = _to
	scale = Vector2.ONE
	z_index = 0
