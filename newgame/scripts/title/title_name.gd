## The game's name on the title as colorful wooden puzzle pieces. They fly in and join; after that the whole name is one
## still picture, made once and kept for the run.
extends Control

const PlayerColors := preload("res://scripts/player_colors.gd")
const Pieces := preload("res://scripts/title/title_pieces.gd")
const Wood := preload("res://scripts/title/title_wood.gd")

## From here on nothing of it moves.
const JOINED_S := 2.0
## When the first piece leaves, how long one flies and its knock as it lands; the last is home by JOINED_S.
const FIRST_S := 0.1
const FLIGHT_S := 0.6
const KNOCK_S := 0.2
## A piece in the air is this much larger, and its shade this much farther off (share of the letter size).
const FLIES_LARGER := 0.55
const FLIES_HIGH := 0.26
## Pictures the one-off viewport needs before its picture can be read.
const BAKE_FRAMES := 2

## Reads the finished name back from the viewport it was drawn in; null where nothing is drawn.
static var grab: Callable = func(view: SubViewport) -> Image:
	return null if DisplayServer.get_name() == "headless" else view.get_texture().get_image()
## The still pictures made this run, by size in device px and color set.
static var _kept: Dictionary[Vector3i, Texture2D] = {}

## The pieces and their layers, in the units the pieces are cut in.
var _board := Node2D.new()
var _wood: Array[Array] = []
var _still := TextureRect.new()
var _time_s := INF
## Where the board's origin lies in this control, and how large a cut unit is.
var _origin := Vector2.ZERO
var _unit := 1.0
## Which pieces had landed when the layers were last put in order.
var _ordered := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	for piece in Pieces.all():
		var layers: Array[Wood] = []
		for layer: int in Wood.LAYERS:
			var one := Wood.new(piece, layer)
			_board.add_child(one)
			layers.append(one)
		_wood.append(layers)
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_still.material = blend
	_still.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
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
	_still.texture = null
	pose(_time_s)
	if is_inside_tree():
		_bake()


func _ready() -> void:
	if size != Vector2.ZERO:
		_bake()


## How it stands `time_s` after the title came up; INF for the finished name.
func pose(time_s: float) -> void:
	_time_s = time_s
	var one := time_s >= JOINED_S and _still.texture != null
	_still.visible = one
	_board.visible = not one
	if one:
		return
	var landed := 0
	for i in _wood.size():
		_pose_piece(i)
		if time_s >= _leaves(i) + FLIGHT_S + KNOCK_S:
			landed = i + 1
	_order(landed)


func shown_pieces() -> int:
	var out := 0
	for i in _wood.size():
		out += 1 if _layer(i, Wood.FACE).visible else 0
	return out


## Where each piece's face is, in the units the pieces are cut in.
func piece_transforms() -> Array[Transform2D]:
	var out: Array[Transform2D] = []
	for i in _wood.size():
		out.append(_layer(i, Wood.FACE).transform)
	return out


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


func _layer(i: int, layer: int) -> Wood:
	var out: Wood = _wood[i][layer]
	return out


## When piece `i` sets off: one after the other.
func _leaves(i: int) -> float:
	var apart := (JOINED_S - FIRST_S - FLIGHT_S - KNOCK_S) / maxf(_wood.size() - 1, 1.0)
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
	for layer: int in Wood.LAYERS:
		var one := _layer(i, layer)
		one.visible = _time_s >= _leaves(i)
		var drop := (Pieces.SHADE_DROP + Vector2(0, FLIES_HIGH * (1.0 - go))) * Pieces.PX
		one.position = at + (drop if layer == Wood.SHADE else Vector2.ZERO)
		one.rotation = turn
		one.scale = Vector2.ONE * big


## The landed pieces lie layer by layer; each one still in the air is whole, above them. They land in their order.
func _order(landed: int) -> void:
	if landed == _ordered:
		return
	_ordered = landed
	var next := 0
	for layer: int in Wood.LAYERS:
		for i in landed:
			_board.move_child(_layer(i, layer), next)
			next += 1
	for i in range(landed, _wood.size()):
		for layer: int in Wood.LAYERS:
			_board.move_child(_layer(i, layer), next)
			next += 1


## Draws the finished name once into a picture of its size on the screen, unless this run has one already. Until it is
## there the pieces stand at home, which looks the same.
func _bake() -> void:
	var dense := get_viewport().get_screen_transform().get_scale().x
	var px := Vector2i((size * dense).ceil())
	var key := Vector3i(px.x, px.y, PlayerColors.active())
	if not _kept.has(key):
		var view := _drawing(px, dense)
		add_child(view)
		for i in BAKE_FRAMES:
			await get_tree().process_frame
			if not is_instance_valid(view) or not is_inside_tree():
				return
		var image: Image = grab.call(view)
		view.queue_free()
		if image != null and not _kept.has(key):
			_kept[key] = ImageTexture.create_from_image(image)
	if _kept.has(key):
		_still.texture = _kept[key]
		pose(_time_s)


## A viewport with the whole name standing in it, drawn one time.
func _drawing(px: Vector2i, dense: float) -> SubViewport:
	var view := SubViewport.new()
	view.size = px
	view.transparent_bg = true
	view.disable_3d = true
	view.msaa_2d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var board := Node2D.new()
	board.position = _origin * dense
	board.scale = Vector2.ONE * _unit * dense
	view.add_child(board)
	for layer: int in Wood.LAYERS:
		for piece in Pieces.all():
			var one := Wood.new(piece, layer)
			var drop := Pieces.SHADE_DROP * Pieces.PX if layer == Wood.SHADE else Vector2.ZERO
			one.transform = Transform2D(piece.tilt, piece.home + drop)
			board.add_child(one)
	return view
