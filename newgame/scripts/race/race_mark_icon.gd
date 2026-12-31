## The small picture in a race mark: a flag for the lap, a bolt for the bolts, a clock for the last call, with the dark
## outline and soft shadow of the mark's letters. Each is painted once for its size into a picture and kept, so that it
## costs one draw.
extends Control

## As the marks' icon numbers (race_mark.gd).
const FLAG := 1
const BOLT := 2
const CLOCK := 3

## The pictures are drawn on a square this wide, with this much more under it for the shadow.
const SIDE_UNITS := 100.0
const HIGH_UNITS := 108.0
## The ink of style.gd and the gold of the marks, as the drawings write them.
const INK := "#241c3a"
const SHADOW := "#241c3a' fill-opacity='0.35"
const DRAWINGS: Dictionary[int, String] = {
	FLAG: "<rect x='24' y='13' width='74' height='56' fill='%SHADOW%'/>"
		+ "<line x1='16' y1='4' x2='16' y2='100' stroke='%INK%' stroke-width='16' stroke-linecap='round'/>"
		+ "<rect x='24' y='6' width='74' height='56' fill='#ffffff'/>"
		+ "<path d='M24 6h25v28h-25z M73 6h25v28h-25z M49 34h24v28h-24z' fill='%INK%'/>"
		+ "<rect x='24' y='6' width='74' height='56' fill='none' stroke='%INK%' stroke-width='11'/>",
	BOLT: "<defs><linearGradient id='gold' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#ffd23f'/>"
		+ "<stop offset='1' stop-color='#f29a12'/></linearGradient></defs>"
		+ "<path d='M95 57L72.5 96H27.5L5 57L27.5 18H72.5Z' fill='%SHADOW%'/>"
		+ "<path d='M95 50L72.5 89H27.5L5 50L27.5 11H72.5Z' fill='url(#gold)' stroke='%INK%' stroke-width='11'"
		+ " stroke-linejoin='round'/>"
		+ "<circle cx='50' cy='50' r='18' fill='#ffffff' stroke='%INK%' stroke-width='7'/>",
	CLOCK: "<circle cx='50' cy='57' r='45' fill='%SHADOW%'/>"
		+ "<circle cx='50' cy='50' r='43' fill='#ffffff' stroke='%INK%' stroke-width='11'/>"
		+ "<path d='M50 23V50H71' fill='none' stroke='%INK%' stroke-width='9' stroke-linecap='round'"
		+ " stroke-linejoin='round'/>",
}

## The pictures painted so far, by kind and size.
static var _painted: Dictionary[String, Texture2D] = {}

var _kind: int


func _init(kind: int) -> void:
	_kind = kind
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var side := roundi(size.x)
	if side <= 0:
		return
	var key := "%d:%d" % [_kind, side]
	if not _painted.has(key):
		_painted[key] = _paint(_kind, side)
	draw_texture_rect(_painted[key], Rect2(0, 0, side, side * HIGH_UNITS / SIDE_UNITS), false)


static func _paint(kind: int, side: int) -> Texture2D:
	var drawing := DRAWINGS[kind].replace("%SHADOW%", SHADOW).replace("%INK%", INK)
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>%s</svg>" % [
		int(SIDE_UNITS), int(HIGH_UNITS), drawing]
	var picture := Image.new()
	picture.load_svg_from_string(svg, side / SIDE_UNITS)
	return ImageTexture.create_from_image(picture)
