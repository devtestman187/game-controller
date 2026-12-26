## The loading screen at the app's start: under a cover in the title's paper, one entry of effects_ahead.gd is drawn a
## picture. A bar fills by the entries that are done; a run too quick to be seen as loading shows the paper alone.
## Nothing on it moves by itself, as a first draw may stop the picture for a moment. No words.
extends Control

## All entries are drawn, or the time is up.
signal done

const Entry := preload("res://scripts/effect_entry.gd")
const Effects := preload("res://scripts/effects_ahead.gd")
const HouseEffects := preload("res://scripts/house/house_effects.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Style := preload("res://scripts/style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

## The bar and the faces show only when it takes longer than this.
const SHOWN_AFTER_MS := 300
## Past this the app goes on with what is drawn.
const LIMIT_MS := 10000
## The title's four faces, so that the two screens are seen as one; shares of the safe height.
const FACES := 4
const FACE_HIGH := 0.18
const FACE_GAP := 0.25
const FACE_TOP := 0.28
## The bar: shares of the safe width and height, its edge's share of its own height, and where it stands.
const BAR_WIDE := 0.56
const BAR_HIGH := 0.11
const BAR_TOP := 0.58
const EDGE_SHARE := 0.1

var entries: Array[Entry] = []
## The safe area (safe_area.gd).
var safe: Variant = null
var clock := func() -> int: return Time.get_ticks_msec()

var _cover := ColorRect.new()
var _shown := Control.new()
var _bar := Panel.new()
var _fill := Panel.new()
var _stage: Node3D
var _piece: Node3D
var _next := 0
var _from_ms := 0


func _ready() -> void:
	name = "Loading"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = HouseEffects.stage()
	add_child(_stage)
	_cover.name = "Cover"
	_cover.color = Style.PAPER
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	_build()
	resized.connect(_layout)
	_layout()
	_from_ms = clock.call()


func _process(_delta: float) -> void:
	var waited: int = clock.call() - _from_ms
	if _piece != null:
		_piece.free()
		_piece = null
	_show_progress(waited)
	if _next >= entries.size() or waited >= LIMIT_MS:
		if _next < entries.size():
			push_warning("loading gave up after %d of %d" % [_next, entries.size()])
		set_process(false)
		done.emit()
		return
	_draw_next()


func _draw_next() -> void:
	var entry := entries[_next]
	_next += 1
	var made: Variant = entry.make.call()
	if not made is Node3D:
		push_warning("loading skipped " + entry.name)
		return
	_piece = made
	Effects.keep(_piece)
	_stage.add_child(_piece)


# Every entry before the next one has been drawn.
func _show_progress(waited: int) -> void:
	_shown.visible = waited >= SHOWN_AFTER_MS
	_bar.visible = _shown.visible
	var inside := _bar.size - Vector2.ONE * _bar.size.y * EDGE_SHARE * 2.0
	_fill.size = Vector2(inside.x * _next / maxi(entries.size(), 1), inside.y)
	_fill.visible = _next > 0


func _build() -> void:
	_shown.name = "Shown"
	_shown.visible = false
	add_child(_shown)
	for seat in FACES:
		var face := TextureRect.new()
		face.name = "Face%d" % seat
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		face.texture = Heads.of(seat + 1)
		_shown.add_child(face)
	_bar.name = "Bar"
	_bar.visible = false
	add_child(_bar)
	_fill.name = "Fill"
	_bar.add_child(_fill)


func _layout() -> void:
	var area := SafeArea.of(get_viewport(), safe)
	var side := area.size.y * FACE_HIGH
	var step := side * (1.0 + FACE_GAP)
	var left := area.get_center().x - (step * FACES - side * FACE_GAP) / 2.0
	for i in FACES:
		var face := _shown.get_child(i) as TextureRect
		face.size = Vector2(side, side)
		face.position = Vector2(left + step * i, area.position.y + area.size.y * FACE_TOP)
	_bar.size = Vector2(area.size.x * BAR_WIDE, area.size.y * BAR_HIGH)
	_bar.position = Vector2(area.get_center().x - _bar.size.x / 2.0, area.position.y + area.size.y * BAR_TOP)
	var edge := int(_bar.size.y * EDGE_SHARE)
	_bar.add_theme_stylebox_override("panel", _round(Style.CARD, edge, _bar.size.y))
	_fill.position = Vector2.ONE * _bar.size.y * EDGE_SHARE
	_fill.add_theme_stylebox_override("panel", _round(Style.ACCENT, 0, _bar.size.y))


static func _round(fill: Color, edge: int, high: float) -> StyleBoxFlat:
	var out := StyleBoxFlat.new()
	out.bg_color = fill
	out.border_color = Style.INK
	out.set_border_width_all(edge)
	out.set_corner_radius_all(int(high / 2.0))
	return out
