## One choice on the picking page: a color's round swatch or a head wearing a hat. The chosen one has a thick frame, a
## warm fill and a tick; a taken color is greyed, its swatch faded and its holder's head on it.
extends Button

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const PlayerMark := preload("res://scripts/party/screens/player_mark.gd")

## How strongly a taken color and its holder's head show.
const TAKEN_SWATCH_ALPHA := 0.3
const TAKEN_HEAD_ALPHA := 0.7
## Shares of the cell's shorter side: the swatch, the head and the tick's badge, small enough to leave the face free.
const SWATCH_SHARE := 0.74
const HEAD_SHARE := 0.94
const BADGE_SHARE := 0.28
## The tick inside its badge.
const TICK_SHARE := 0.76

var _swatch := Panel.new()
var _head := Parts.head_rect("Head", true)
var _badge := Panel.new()
var _tick := PlayerMark.new()
## The color of the swatch that shows, and whether the cell wears its state's frame since it was placed.
var _swatch_color := Color.BLACK
var _marked := false


func _init() -> void:
	_swatch.name = "Swatch"
	_head.visible = false
	_badge.name = "Tick"
	_badge.visible = false
	_tick.show_mark(PlayerMark.Mark.READY)
	_swatch.visible = false
	for node: Control in [_swatch, _head, _badge]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(node)
	_badge.add_child(_tick)


## Puts the cell on its rectangle and its parts inside it; high is the safe height.
func place(rect: Rect2, area: Rect2) -> void:
	Parts.place(self, rect, Parts.CORNER_TEXT, area)
	# The frames and the swatch's round box have this area's sizes: both are due again.
	_marked = false
	_swatch.visible = false
	var short := minf(rect.size.x, rect.size.y)
	_center(_swatch, short * SWATCH_SHARE, rect.size)
	_center(_head, short * HEAD_SHARE, rect.size)
	var side := short * BADGE_SHARE
	var inset := Parts.edge_px(area.size.y) * 2.0
	# At the foot, so that it hides no hat.
	_badge.position = rect.size - Vector2.ONE * (side + inset)
	_badge.size = Vector2(side, side)
	_tick.position = Vector2.ONE * side * (1.0 - TICK_SHARE) / 2.0
	_tick.size = Vector2.ONE * side * TICK_SHARE
	_badge.add_theme_stylebox_override("panel", Parts.disc(Style.CARD, int(side), area.size.y))


## The head painted on it, or none; its longer side in pixels tells how large it has to be painted.
func head_side() -> float:
	return _head.size.x


func show_swatch(color: Color, high: float) -> void:
	if _swatch.visible and color == _swatch_color:
		return
	_swatch_color = color
	_swatch.add_theme_stylebox_override("panel", Parts.disc(color, int(_swatch.size.x), high))
	_swatch.visible = true


func show_head(texture: Texture2D) -> void:
	_head.texture = texture
	_head.visible = texture != null


## A taken cell takes no press and no focus.
func mark_state(chosen: bool, taken: bool, high: float) -> void:
	if _marked and chosen == _badge.visible and taken == disabled:
		return
	_marked = true
	Parts.mark(self, chosen, high)
	disabled = taken
	focus_mode = Control.FOCUS_NONE if taken else Control.FOCUS_ALL
	_badge.visible = chosen
	_swatch.modulate.a = TAKEN_SWATCH_ALPHA if taken else 1.0
	_head.modulate.a = TAKEN_HEAD_ALPHA if taken else 1.0


func _center(node: Control, side: float, inside: Vector2) -> void:
	node.size = Vector2(side, side)
	node.position = (inside - node.size) / 2.0
