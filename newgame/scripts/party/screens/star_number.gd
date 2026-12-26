## A number of points with the gold star beside it, on a warm yellow plate, so that a child sees at once that it is
## points. It stands at `anchor` by the share `hold` of its size, and pops in once, softly, when new words come.
extends Panel

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Style := preload("res://scripts/style.gd")
const Star := preload("res://scripts/town/town_star.gd")

## Shares of the text's size: the star's side, a little over the letters, the gap to them and the room at each end.
const STAR_SIDE := 1.1
const GAP := 0.1
const PAD := 0.2
## The pop grows from this size to the full one, never past it, so that it covers nothing, in this long.
const POP_FROM := 0.6
const POP_S := 0.35

var label: Label
var star := Star.new()
## Where it stands in its parent, and which point of itself stands there: (1, 0.5) is its right edge's middle.
var anchor := Vector2.ZERO
var hold := Vector2.ZERO

var _px := 16
## The text is made smaller where its words, star and all, would be wider than this.
var _most_wide := INF
var _pop: Tween


## The number's label is `node_name`, its star `node_name` + "Star".
func _init(node_name: String) -> void:
	name = node_name + "Plate"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	label = Style.label("", Style.number_font(), _px)
	label.name = node_name
	star.name = node_name + "Star"
	add_child(star)
	add_child(label)


## The largest text whose words still fit, star and all, in `wide` px.
static func px_within(wide: float, widest: String) -> int:
	var letters := Style.number_font().get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, Parts.MEASURE_PX).x
	return int(wide / (letters / Parts.MEASURE_PX + STAR_SIDE + GAP + PAD * 2.0))


## "" for no number. True when something changed.
func say(words: String) -> bool:
	if label.text == words:
		return false
	label.text = words
	visible = words != ""
	_arrange()
	if visible:
		pop()
	return true


func set_text_size(px: int, most_wide := INF) -> void:
	_px = px
	_most_wide = most_wide
	_arrange()


func pop() -> void:
	if _pop != null:
		_pop.kill()
	if not is_inside_tree():
		return
	scale = Vector2.ONE * POP_FROM
	_pop = create_tween()
	_pop.tween_property(self, "scale", Vector2.ONE, POP_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Ends a pop at once at the full size: under Pause nothing moves.
func settle() -> void:
	if _pop != null:
		_pop.kill()
	scale = Vector2.ONE


func _arrange() -> void:
	var px := _px if _most_wide == INF else mini(_px, px_within(_most_wide, label.text))
	label.add_theme_font_size_override("font_size", px)
	var font := label.get_theme_font("font")
	var high := ceilf(font.get_height(px))
	var letters := ceilf(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var side := minf(roundf(px * STAR_SIDE), high)
	var pad := roundf(px * PAD)
	var gap := roundf(px * GAP)
	size = Vector2(pad * 2.0 + side + gap + letters, high)
	position = (anchor - size * hold).round()
	pivot_offset = size / 2.0
	star.position = Vector2(pad, roundf((high - side) / 2.0))
	star.size = Vector2(side, side)
	star.queue_redraw()
	label.position = Vector2(pad + side + gap, 0.0)
	label.size = Vector2(letters, high)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Parts.CHOSEN_FILL
	plate.set_corner_radius_all(roundi(high / 2.0))
	add_theme_stylebox_override("panel", plate)


func place_at(at: Vector2, share: Vector2) -> void:
	anchor = at
	hold = share
	_arrange()
