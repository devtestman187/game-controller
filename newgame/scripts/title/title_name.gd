## The game's name on the title as colorful wooden puzzle pieces. They fly in and join; after that the whole name is one
## still picture. Pieces and name are cut from one sheet (title_sheet.gd), made once and kept for the run.
extends Control

const PlayerColors := preload("res://scripts/player_colors.gd")
const Pieces := preload("res://scripts/title/title_pieces.gd")
const Sheet := preload("res://scripts/title/title_sheet.gd")

## From here on nothing of it moves.
const JOINED_S := 2.0
## When the first piece leaves, how long one flies and its knock as it lands; the last is home by JOINED_S.
const FIRST_S := 0.1
const FLIGHT_S := 0.6
const KNOCK_S := 0.2
## A piece in the air is this much larger, and its shade this much farther off (share of the letter size).
const FLIES_LARGER := 0.55
const FLIES_HIGH := 0.26
## A flying piece larger than this is shown from its large tile.
const LIFTED_OVER := 1.2

## Reads the sheet back from the viewport it was drawn in; null where nothing is drawn.
static var grab: Callable = func(view: SubViewport) -> Image:
	return null if DisplayServer.get_name() == "headless" else view.get_texture().get_image()
## The sheets made or being made this run, by the name's size in device px and color set.
static var _kept: Dictionary[Vector3i, Sheet] = {}

## The pieces' quads, in the units the pieces are cut in: Sheet.TILES to a piece.
var _board := Node2D.new()
var _quads: Array[Sprite2D] = []
var _still := TextureRect.new()
var _blend := CanvasItemMaterial.new()
var _time_s := INF
## Where the board's origin lies in this control, and how large a cut unit is.
var _origin := Vector2.ZERO
var _unit := 1.0
## The sheet shown, which after a resize is the old one until the new one is there; and the one wanted.
var _sheet: Sheet
var _sheet_key := Vector3i.ZERO
var _wanted := Vector3i.ZERO
## Each piece's face, and where its shade lies.
var _places: Array[Transform2D] = []
var _shades: Array[Vector2] = []
## Which pieces had landed when the quads were last put in order.
var _ordered := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	_blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	for i in Pieces.all().size() * Sheet.TILES:
		var quad := Sprite2D.new()
		quad.centered = false
		quad.region_enabled = true
		quad.material = _blend
		quad.visible = false
		_board.add_child(quad)
		_quads.append(quad)
	_places.resize(Pieces.all().size())
	_shades.resize(Pieces.all().size())
	_still.material = _blend
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_still.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_still.visible = false
	add_child(_still)


## Fits the name into this rect (in the parent's px), as large as it goes, in its middle.
func lay_out(rect: Rect2) -> void:
	position = rect.position
	size = rect.size
	var bounds := Pieces.bounds()
	_unit = minf(rect.size.x / bounds.size.x, rect.size.y / bounds.size.y)
	_origin = rect.size * 0.5 - bounds.get_center() * _unit
	_board.position = _origin
	_board.scale = Vector2.ONE * _unit
	_still.size = rect.size
	if is_inside_tree():
		_bake()
	pose(_time_s)


func _ready() -> void:
	if size != Vector2.ZERO:
		_bake()


## Made anew if the color set in use is another than the one it was made in; to be asked in any picture.
func repaint() -> void:
	if _wanted != Vector3i.ZERO and _wanted.z != PlayerColors.active() and is_inside_tree():
		_bake()


## How it stands `time_s` after the title came up; INF for the finished name.
func pose(time_s: float) -> void:
	_time_s = time_s
	# The one picture is up and stays.
	if _still.visible and time_s >= JOINED_S:
		return
	var landed := 0
	for i in _places.size():
		_pose_piece(i)
		if time_s >= _leaves(i) + FLIGHT_S + KNOCK_S:
			landed = i + 1
	var one := time_s >= JOINED_S and _still.texture != null
	_still.visible = one
	_board.visible = not one
	if not one:
		_order(landed)


## Whether the finished name and all the pieces are in their picture, at the size laid out last.
func is_ready() -> bool:
	return _sheet != null and _sheet_key == _wanted


func shown_pieces() -> int:
	var out := 0
	for i in _places.size():
		out += 1 if _time_s >= _leaves(i) else 0
	return out


## Where each piece's face is, in the units the pieces are cut in.
func piece_transforms() -> Array[Transform2D]:
	return _places.duplicate()


func piece_colors() -> Array[Color]:
	var out: Array[Color] = []
	for piece in Pieces.all():
		out.append(PlayerColors.of(piece.color_number))
	return out


## What the finished name covers, in the parent's px.
func ink_rect() -> Rect2:
	var bounds := Pieces.bounds()
	return Rect2(position + _origin + bounds.position * _unit, bounds.size * _unit)


func is_one_picture() -> bool:
	return _still.visible


## When piece `i` sets off: one after the other.
func _leaves(i: int) -> float:
	var apart := (JOINED_S - FIRST_S - FLIGHT_S - KNOCK_S) / maxf(_places.size() - 1, 1.0)
	return FIRST_S + apart * i


## From above or from a side, never from below, where the buttons are. In the units the pieces are cut in.
func _from(i: int) -> Vector2:
	var view := _view()
	var share := fposmod(i * 0.618, 1.0)
	var far := Pieces.PX * _unit
	var spots: Array[Vector2] = [Vector2(-far, view.y * (0.1 + 0.5 * share)),
		Vector2(view.x * (0.1 + 0.35 * share), -far), Vector2(view.x + far, view.y * (0.25 + 0.35 * share)),
		Vector2(view.x * (0.45 + 0.35 * share), -far)]
	return (spots[i % 4] - position - _origin) / _unit


## The screen the pieces fly over.
func _view() -> Vector2:
	return get_viewport_rect().size if is_inside_tree() else (position + size) * 1.2


func _pose_piece(i: int) -> void:
	var piece := Pieces.all()[i]
	var u := clampf((_time_s - _leaves(i)) / FLIGHT_S, 0.0, 1.0)
	var go := 1.0 - pow(1.0 - u, 3.0)
	var at := piece.home
	var turn := piece.tilt
	var big := 1.0
	if u < 1.0:
		var arc := sin(go * PI) * _view().y * 0.07 / _unit
		at = _from(i).lerp(piece.home, go) + Vector2(0, -arc)
		turn += (1.2 + fposmod(i * 0.77, 1.4)) * (1.0 if i % 2 == 0 else -1.0) * (1.0 - go)
		big += FLIES_LARGER * (1.0 - go)
	# A small knock as it lands.
	var since := _time_s - _leaves(i) - FLIGHT_S
	if since > 0.0 and since < KNOCK_S:
		big += sin(since / KNOCK_S * PI) * 0.09
	_places[i] = Transform2D(turn, Vector2.ONE * big, 0.0, at)
	_shades[i] = at + (Pieces.SHADE_DROP + Vector2(0, FLIES_HIGH * (1.0 - go))) * Pieces.PX
	_show_piece(i, u < 1.0 and big > LIFTED_OVER)


## A lifted piece is its two large tiles; else its four layers, which can lie among its neighbors'.
func _show_piece(i: int, lifted: bool) -> void:
	var there := _time_s >= _leaves(i)
	for kind: int in Sheet.TILES:
		var quad := _quads[Sheet.tile(i, kind)]
		quad.visible = there and lifted == Sheet.is_lifted(kind)
		if not quad.visible or _sheet == null:
			continue
		var larger := Sheet.LIFTED_SIZE if Sheet.is_lifted(kind) else 1.0
		var shade := kind == Sheet.SHADE or kind == Sheet.LIFTED_SHADE
		quad.position = _shades[i] if shade else _places[i].origin
		# The tile is drawn already leaning as the piece lies, so only the rest of the turn is added.
		quad.rotation = _places[i].get_rotation() - Pieces.all()[i].tilt
		quad.scale = _places[i].get_scale() / (_sheet.unit_px * larger)


## The landed pieces lie layer by layer; each one still in the air is whole, above them. They land in their order.
func _order(landed: int) -> void:
	if landed == _ordered:
		return
	_ordered = landed
	var next := 0
	for kind: int in Sheet.TILES:
		for i in landed:
			_board.move_child(_quads[Sheet.tile(i, kind)], next)
			next += 1
	for i in range(landed, _places.size()):
		for kind: int in Sheet.TILES:
			_board.move_child(_quads[Sheet.tile(i, kind)], next)
			next += 1


## Has the sheet for the size on the screen made, unless this run has it already.
func _bake() -> void:
	var dense := get_viewport().get_screen_transform().get_scale().x
	var px := Vector2i((size * dense).ceil())
	var key := Vector3i(px.x, px.y, PlayerColors.active())
	_wanted = key
	if not _kept.has(key):
		# Of the sizes before, only one still being made stays; a name that shows one holds it by itself.
		for old: Vector3i in _kept.keys():
			if _kept[old].done:
				_kept.erase(old)
		_kept[key] = Sheet.new(px, _origin * dense, _unit * dense)
		_kept[key].make(get_tree().root, grab)
	var sheet := _kept[key]
	while not sheet.done:
		await get_tree().process_frame
		if not is_inside_tree() or _wanted != key:
			return
	if sheet.texture == null:
		_kept.erase(key)
		return
	_use(sheet, key)


func _use(sheet: Sheet, key: Vector3i) -> void:
	_sheet = sheet
	_sheet_key = key
	for i in _quads.size():
		_quads[i].texture = sheet.texture
		_quads[i].region_rect = Rect2(sheet.regions[i])
		_quads[i].offset = sheet.offsets[i]
	var whole := AtlasTexture.new()
	whole.atlas = sheet.texture
	whole.region = Rect2(Vector2.ZERO, sheet.name_px)
	_still.texture = whole
	pose(_time_s)
