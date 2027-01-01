## One mark of the race's flat layer: outlined words and a small picture, with no card under them, so that the race
## shows round them. In front to back: words ("Last call!"), the picture, the number, and the small words after it
## ("nd", " of 5"). The dark outline, not a box, parts the light text from road, grass, gravel and water.
extends Control

enum Icon { NONE, FLAG, BOLT, CLOCK }

## Its words or sizes changed, so it looks different.
signal changed

const Style := preload("res://scripts/style.gd")
const MarkIcon := preload("res://scripts/race/race_mark_icon.gd")

const FONT := "res://assets/fonts/fredoka/Fredoka-Variable.ttf"
const WEIGHT := 700
## The light fills of the place's gold, top to bottom, and where the middle one lies; every one reads on the ink.
const GOLD: Array[Color] = [Color("fff3b0"), Color("ffd23f"), Color("f29a12")]
const GOLD_MIDDLE := 0.45
## How far the glyphs lean, as x per y.
const SLANT := 0.14
## The outline, its shadow and the room round the ink, as shares of the number's font size. A capital's height, and the
## line's height above and under the baseline, which keeps the label's box close to its ink.
const OUTLINE := 0.2
const LEAST_OUTLINE_PX := 4
const SHADOW_DOWN := 0.06
const SHADOW_ALPHA := 0.35
const CAP := 0.72
const ASCENT := 0.8
const DESCENT := 0.2
const PAD_SIDE := 0.12
const PAD_TOP := 0.1
const PAD_UNDER := 0.2
## The picture's side and the gap after words and picture, as shares of the number's font size.
const ICON_SIDE := 0.8
const GAP := 0.14

var icon: Icon
var label := Label.new()
var lead := Label.new()
var tail := Label.new()

var _gold := false
var _main_px := 16
var _small_px := 16
var _most_wide := INF
var _least_px := 0
var _picture: MarkIcon
var _paint: ShaderMaterial


func _init(picture := Icon.NONE, gold := false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon = picture
	_gold = gold
	for part: Label in [lead, label, tail]:
		_dress(part)
		add_child(part)
	if icon != Icon.NONE:
		_picture = MarkIcon.new(icon)
		add_child(_picture)
	if gold:
		_paint = _gold_paint()
		label.material = _paint
		tail.material = _paint


## main_px: the number's font size; small_px: the words'. Words that make the mark wider than most_wide shrink, not
## under least_px, and then give way. The same sizes again cost nothing: a phone asks with every message of the race.
func set_sizes(main_px: int, small_px: int, most_wide := INF, least_px := 0) -> void:
	var same := main_px == _main_px and small_px == _small_px and most_wide == _most_wide and least_px == _least_px
	# A mark that was never laid out has no size yet.
	if same and size != Vector2.ZERO:
		return
	_main_px = main_px
	_small_px = small_px
	_most_wide = most_wide
	_least_px = least_px
	_fit()


## Words before the picture, the number, and the small words after it; "" for none. Made anew only when one changes.
func show_parts(before: String, main: String, after := "") -> void:
	if lead.text == before and label.text == main and tail.text == after:
		return
	lead.text = before
	label.text = main
	tail.text = after
	_fit()


## The words that show, as one text.
func says() -> String:
	var number := label.text + tail.text
	return number if lead.text.is_empty() or not lead.visible else "%s %s" % [lead.text, number]


## The colors a part's letters are filled with.
func fills(part: Label) -> Array[Color]:
	if _gold and part != lead:
		return GOLD
	return [part.get_theme_color("font_color")]


func _dress(part: Label) -> void:
	var font := FontVariation.new()
	font.base_font = load(FONT)
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): WEIGHT}
	font.variation_transform = Transform2D(Vector2(1.0, SLANT), Vector2(0.0, 1.0), Vector2.ZERO)
	part.add_theme_font_override("font", font)
	part.add_theme_color_override("font_color", Color.WHITE)
	part.add_theme_color_override("font_outline_color", Style.INK)
	part.add_theme_color_override("font_shadow_color", Color(Style.INK, SHADOW_ALPHA))
	part.add_theme_constant_override("shadow_offset_x", 0)
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _fit() -> void:
	var small := _small_px
	lead.visible = not lead.text.is_empty()
	while lead.visible and _wide(small) > _most_wide and small > _least_px:
		small -= 1
	if lead.visible and _wide(small) > _most_wide:
		lead.visible = false
	var baseline := ceilf(_main_px * (PAD_TOP + CAP))
	var x := ceilf(_main_px * PAD_SIDE)
	var gap := roundf(_main_px * GAP)
	if lead.visible:
		x += _place(lead, small, Vector2(x, baseline)) + gap
	if _picture != null:
		var side := roundf(_main_px * ICON_SIDE)
		_picture.position = Vector2(x, roundf(baseline - (_main_px * CAP + side) / 2.0))
		_picture.size = Vector2.ONE * side
		_picture.queue_redraw()
		x += side + gap
	x += _place(label, _main_px, Vector2(x, baseline))
	x += _place(tail, _small_px, Vector2(x, baseline))
	size = Vector2(x + ceilf(_main_px * PAD_SIDE), baseline + ceilf(_main_px * PAD_UNDER))
	pivot_offset = size / 2.0
	if _paint != null:
		_paint.set_shader_parameter("top_px", _main_px * (ASCENT - CAP))
		_paint.set_shader_parameter("high_px", _main_px * CAP)
	changed.emit()


# The mark's width with the words before at this font size.
func _wide(small: int) -> float:
	var wide := _main_px * PAD_SIDE * 2.0 + _text_wide(label, _main_px) + _text_wide(tail, _small_px)
	if lead.visible:
		wide += _text_wide(lead, small) + _main_px * GAP
	if _picture != null:
		wide += _main_px * (ICON_SIDE + GAP)
	return wide


static func _text_wide(part: Label, px: int) -> float:
	return ceilf(part.get_theme_font("font").get_string_size(part.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)


# Puts a part with its baseline at `at` and returns its width.
func _place(part: Label, px: int, at: Vector2) -> float:
	var font := part.get_theme_font("font") as FontVariation
	font.spacing_top = 0
	font.spacing_bottom = 0
	font.spacing_top = roundi(px * ASCENT) - roundi(font.get_ascent(px))
	font.spacing_bottom = roundi(px * DESCENT) - roundi(font.get_descent(px))
	part.add_theme_font_size_override("font_size", px)
	part.add_theme_constant_override("outline_size", maxi(LEAST_OUTLINE_PX, roundi(px * OUTLINE)))
	part.add_theme_constant_override("shadow_outline_size", maxi(LEAST_OUTLINE_PX, roundi(px * OUTLINE)))
	part.add_theme_constant_override("shadow_offset_y", maxi(1, roundi(px * SHADOW_DOWN)))
	var wide := _text_wide(part, px)
	part.visible = not part.text.is_empty()
	part.update_minimum_size()
	part.size = Vector2(wide, font.get_height(px))
	part.position = Vector2(at.x, at.y - roundi(px * ASCENT))
	return wide


# Turns the white letters into the gold; the ink outline and the shadow stay.
static func _gold_paint() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform vec4 light : source_color;
uniform vec4 middle : source_color;
uniform vec4 deep : source_color;
uniform float at_middle;
uniform float top_px;
uniform float high_px;
varying float at_y;
void vertex() {
	at_y = VERTEX.y;
}
void fragment() {
	if (COLOR.r > 0.9 && COLOR.b > 0.9) {
		float t = clamp((at_y - top_px) / high_px, 0.0, 1.0);
		COLOR.rgb = t < at_middle ? mix(light.rgb, middle.rgb, t / at_middle)
			: mix(middle.rgb, deep.rgb, (t - at_middle) / (1.0 - at_middle));
	}
}
"""
	var paint := ShaderMaterial.new()
	paint.shader = shader
	paint.set_shader_parameter("light", GOLD[0])
	paint.set_shader_parameter("middle", GOLD[1])
	paint.set_shader_parameter("deep", GOLD[2])
	paint.set_shader_parameter("at_middle", GOLD_MIDDLE)
	return paint
