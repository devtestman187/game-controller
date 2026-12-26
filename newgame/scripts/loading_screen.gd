## The loading screen at the app's start: under a cover in the title's paper, first the game's code is read on a thread
## (code_ahead.gd), then one entry of effects_ahead.gd is drawn a picture. The title's faces are there from the first
## picture, as on the engine's start picture before it; a bar joins them when it takes a while and fills by what is done.
## Nothing on it moves by itself, as a first draw may stop the picture for a moment. No words.
## It preloads nothing of the game: it must be on the screen before the game is read.
extends Control

## All entries are drawn, or the time is up.
signal done

const Entry := preload("res://scripts/effect_entry.gd")
const CodeAhead := preload("res://scripts/code_ahead.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Style := preload("res://scripts/style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

## The bar shows only when it takes longer than this.
const SHOWN_AFTER_MS := 300
## Past this the app goes on with what is read, and then past this again with what is drawn.
const LIMIT_MS := 10000
## Of the bar, what reading the code fills; drawing fills the rest. Reading is by far the longer on a TV.
const CODE_SHARE := 0.8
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
## The script that lists what is drawn and holds it, loaded by name once the code is in.
const EFFECTS := "res://scripts/effects_ahead.gd"

var entries: Array[Entry] = []
## Read on a thread before anything is drawn.
var reader := CodeAhead.new()
## Set to draw the game's own list (effects_ahead.gd) after `entries`; its script is then read by the reader.
var draws_the_game := false
## The safe area (safe_area.gd).
var safe: Variant = null
var clock := func() -> int: return Time.get_ticks_msec()

var _cover := ColorRect.new()
var _faces := Control.new()
var _bar := Panel.new()
var _fill := Panel.new()
var _stage: Node3D
var _piece: Node3D
var _next := 0
var _from_ms := 0
var _phase_from_ms := 0
var _read := false
var _reads := false
var _effects: GDScript


func _ready() -> void:
	name = "Loading"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.name = "Cover"
	_cover.color = Style.PAPER
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	_build()
	resized.connect(_layout)
	_layout()
	_from_ms = clock.call()
	_phase_from_ms = _from_ms


func _process(_delta: float) -> void:
	var now: int = clock.call()
	if _piece != null:
		_piece.free()
		_piece = null
	_show_progress(now - _from_ms)
	if not _read and not _read_on(now):
		return
	var late := now - _phase_from_ms >= LIMIT_MS
	if _next >= entries.size() or late:
		if _next < entries.size():
			push_warning("loading gave up after %d of %d" % [_next, entries.size()])
		set_process(false)
		done.emit()
		return
	_draw_next()


# True when drawing can start in this same picture: there was nothing to read.
func _read_on(now: int) -> bool:
	_reads = _reads or reader.share() < 1.0
	var late := now - _phase_from_ms >= LIMIT_MS
	if not reader.poll() and not late:
		return false
	if late:
		push_warning("loading gave up reading at %d %%" % int(reader.share() * 100.0))
	_read = true
	if _reads:
		_phase_from_ms = now
	if draws_the_game:
		# If the reader was left, this reads the rest at once: the picture stands, but the app goes on.
		_effects = load(EFFECTS) as GDScript
		var listed: Array = _effects.call("entries")
		entries.append_array(listed)
	return not _reads


func _draw_next() -> void:
	var entry := entries[_next]
	_next += 1
	var made: Variant = entry.make.call()
	if not made is Node3D:
		push_warning("loading skipped " + entry.name)
		return
	if _effects == null:
		_effects = load(EFFECTS) as GDScript
	if _stage == null:
		_stage = _effects.call("stage")
		add_child(_stage)
	_piece = made
	_effects.call("keep", _piece)
	_stage.add_child(_piece)


# Every path and every entry before the next one is done.
func _show_progress(waited: int) -> void:
	_bar.visible = waited >= SHOWN_AFTER_MS
	var code := CODE_SHARE if _reads else 0.0
	var drawn := float(_next) / maxi(entries.size(), 1)
	var share := code * reader.share() + (1.0 - code) * drawn
	var inside := _bar.size - Vector2.ONE * _bar.size.y * EDGE_SHARE * 2.0
	_fill.size = Vector2(inside.x * share, inside.y)
	_fill.visible = share > 0.0


func _build() -> void:
	_faces.name = "Faces"
	add_child(_faces)
	for seat in FACES:
		var face := TextureRect.new()
		face.name = "Face%d" % seat
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		face.texture = Heads.of(seat + 1)
		_faces.add_child(face)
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
		var face := _faces.get_child(i) as TextureRect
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
