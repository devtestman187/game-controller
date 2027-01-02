## The loading screen at the app's start: under a cover in the title's paper, first the game's code is read on a thread
## (code_ahead.gd), then one entry of effects_ahead.gd is drawn a picture. The title's faces are there from the first
## picture, as on the engine's start picture before it; a bar joins them when it takes a while and fills by what is done.
## Nothing on it moves by itself, as a first draw may stop the picture for a moment. No words.
## A plain one is bare paper at a change of page while the drawing is quick, and goes at once. A slow one (a first
## start, when every shader is made anew) shows the faces and the bar, and fades over the page that stands behind it.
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
## A plain one shows faces and bar only past this; every later start draws in less.
const PLAIN_SLOW_MS := 400
## Past this the app goes on with what is read, and then past this again with what is drawn.
const LIMIT_MS := 10000
## How long it takes to fade over the title.
const FADE_S := 0.25
## Of the bar, what reading the code fills; drawing fills the rest. Reading is by far the longer on a TV.
const CODE_SHARE := 0.8
## The title's four faces, so that the two screens are seen as one; shares of the safe height.
const FACES := 4
const FACE_HIGH := 0.18
const FACE_GAP := 0.25
const FACE_TOP := 0.28
## The heads are painted at twice their usual size: shown a fifth of the screen high, on a TV.
const FACE_SHARPNESS := 2
## A soft shadow each face stands on: its width, height and middle as shares of the face's side, and how dark.
const SHADOW_SIZE := Vector2(0.86, 0.16)
const SHADOW_Y := 0.98
const SHADOW_ALPHA := 0.22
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
## Set for a cover for drawing the game's list at a change of page: paper alone unless that is slow.
var plain := false
## The safe area (safe_area.gd).
var safe: Variant = null
var clock := func() -> int: return Time.get_ticks_msec()

var _cover := ColorRect.new()
var _faces := Control.new()
var _heads: Array[TextureRect] = []
var _shadows: Array[TextureRect] = []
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
## The camera that saw before the stage's took over.
var _seen_by: Camera3D


## A plain one that draws the game's list, for a change of page. Its code must be read by then.
static func under_paper(safe_rect: Variant) -> Control:
	var script: GDScript = load("res://scripts/loading_screen.gd")
	var cover: Control = script.new()
	cover.set("draws_the_game", true)
	cover.set("plain", true)
	cover.set("safe", safe_rect)
	return cover


## Fades away over what stands behind it, which takes presses from now on.
func leave() -> void:
	name = "Leaving"
	set_process_input(false)
	var all: Array[Node] = find_children("*", "Control", true, false)
	all.append(self)
	for node: Node in all:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE_S)
	fade.tween_callback(queue_free)


func _exit_tree() -> void:
	reader.stop()


func _ready() -> void:
	name = "UnderPaper" if plain else "Loading"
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
	set_process_input(plain)


# An OK would press a button the paper hides. A release goes through: its press was made before. Back is no press
# of a button and goes its step as ever.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept", true):
		get_viewport().set_input_as_handled()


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
		_give_back()
		if plain:
			fill_bar(_bar, _fill, 1.0)
		done.emit()
		if plain:
			_go_from_the_page()
		return
	_draw_next()


# `done` has put the next page up. Quick paper goes in the same picture; faces fade over that page, which may have
# been added above them, and take the drawing's own light with them first.
func _go_from_the_page() -> void:
	if not _faces.visible:
		queue_free()
		return
	if _stage != null:
		_stage.queue_free()
	move_to_front()
	leave()


# The screen goes back to the camera from before, unless a page has come meanwhile with its own.
func _give_back() -> void:
	var sees := get_viewport().get_camera_3d()
	if _stage != null and sees != null and _stage.is_ancestor_of(sees) and is_instance_valid(_seen_by):
		_seen_by.make_current()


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
		_seen_by = get_viewport().get_camera_3d()
		add_child(_stage)
	_piece = made
	_effects.call("keep", _piece)
	_stage.add_child(_piece)


# Every path and every entry before the next one is done.
func _show_progress(waited: int) -> void:
	if plain and waited >= PLAIN_SLOW_MS and _next < entries.size():
		_faces.visible = true
	_bar.visible = _faces.visible and waited >= SHOWN_AFTER_MS
	var code := CODE_SHARE if _reads else 0.0
	var drawn := float(_next) / maxi(entries.size(), 1)
	fill_bar(_bar, _fill, code * reader.share() + (1.0 - code) * drawn)


func _build() -> void:
	_faces.name = "Faces"
	_faces.visible = not plain
	add_child(_faces)
	var shade := _shade()
	for seat in FACES:
		_shadows.append(_picture("Shadow%d" % seat, shade))
	for seat in FACES:
		_heads.append(_picture("Face%d" % seat, Heads.of(seat + 1, false, FACE_SHARPNESS)))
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
		var face := _heads[i]
		face.size = Vector2(side, side)
		face.position = Vector2(left + step * i, area.position.y + area.size.y * FACE_TOP)
		var shadow := _shadows[i]
		shadow.size = SHADOW_SIZE * side
		shadow.position = face.position + Vector2(side / 2.0, side * SHADOW_Y) - shadow.size / 2.0
	_bar.size = Vector2(area.size.x * BAR_WIDE, area.size.y * BAR_HIGH)
	_bar.position = Vector2(area.get_center().x - _bar.size.x / 2.0, area.position.y + area.size.y * BAR_TOP)
	dress_bar(_bar, _fill)


func _picture(node_name: String, texture: Texture2D) -> TextureRect:
	var out := TextureRect.new()
	out.name = node_name
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	out.texture = texture
	_faces.add_child(out)
	return out


# Ink that fades out from its middle.
static func _shade() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.set_color(0, Color(Style.INK, SHADOW_ALPHA))
	fade.set_color(1, Color(Style.INK, 0.0))
	var out := GradientTexture2D.new()
	out.gradient = fade
	out.fill = GradientTexture2D.FILL_RADIAL
	out.fill_from = Vector2(0.5, 0.5)
	out.fill_to = Vector2(1.0, 0.5)
	return out


## The look of a bar of this size and of what fills it, for the TV's small one on the title too.
static func dress_bar(bar: Panel, fill: Panel) -> void:
	var high := bar.size.y
	bar.add_theme_stylebox_override("panel", _round_box(Style.CARD, int(high * EDGE_SHARE), high))
	fill.position = Vector2.ONE * high * EDGE_SHARE
	fill.add_theme_stylebox_override("panel", _round_box(Style.ACCENT, 0, high))


## How full it is, 0 to 1.
static func fill_bar(bar: Panel, fill: Panel, share: float) -> void:
	var inside := bar.size - Vector2.ONE * bar.size.y * EDGE_SHARE * 2.0
	fill.size = Vector2(inside.x * share, inside.y)
	fill.visible = share > 0.0


static func _round_box(fill: Color, edge: int, high: float) -> StyleBoxFlat:
	var out := StyleBoxFlat.new()
	out.bg_color = fill
	out.border_color = Style.INK
	out.set_border_width_all(edge)
	out.set_corner_radius_all(int(high / 2.0))
	return out
