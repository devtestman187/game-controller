## The one picture the title's name is shown from, made before the show: the finished name at its top left, and under it
## every piece's layers as tiles, so that all that flies is cut from one texture and drawn in one go.
extends RefCounted

const Pieces := preload("res://scripts/title/title_pieces.gd")
const Piece := preload("res://scripts/title/title_piece.gd")
const Wood := preload("res://scripts/title/title_wood.gd")

## The tiles of one piece: its four layers as it lies, then, as large as it flies, its shade and the whole of it.
enum { SHADE, INK, SIDE, FACE, LIFTED_SHADE, LIFTED, TILES }

## How much larger the tile of a flying piece is, so that it is never stretched past its picture.
const LIFTED_SIZE := 1.55
## Empty px round each tile, so that none takes color from its neighbor.
const GAP_PX := 2
## The sheet is at least this wide, so that it does not grow too tall on a small screen.
const MIN_WIDTH_PX := 2048
## Pieces whose one layer is drawn in one picture, so that no picture takes long to make.
const PIECES_A_STEP := 13
## Pictures the one-off viewport needs before its picture can be read.
const BAKE_FRAMES := 2

## The size the finished name has on the screen, in device px.
var name_px: Vector2i
## Where the board's origin lies in the finished name, and the device px of one cut unit.
var origin_px: Vector2
var unit_px := 1.0
## Each tile's place in the sheet, and from its piece's place to its corner, in the sheet's px; TILES to a piece.
var regions: Array[Rect2i] = []
var offsets: Array[Vector2] = []
var size_px: Vector2i
## Null until made, and where nothing can be read back.
var texture: Texture2D
var done := false


func _init(px: Vector2i, origin: Vector2, unit: float) -> void:
	name_px = px
	origin_px = origin
	unit_px = unit
	_plan()


static func tile(piece: int, kind: int) -> int:
	return piece * TILES + kind


## Whether a tile of this kind is for a piece in the air.
static func is_lifted(kind: int) -> bool:
	return kind >= LIFTED_SHADE


## Draws everything into a viewport under `root` and reads it back through `grab`. One layer of some pieces is added a
## picture, from the bottom up. The compatibility renderer also draws it then, over what is there already, so that no
## picture draws much. The others smooth the edges with MSAA, which cannot draw over an earlier picture, so they draw
## all of it at the end.
func make(root: Window, grab: Callable) -> void:
	var view := _viewport()
	root.add_child.call_deferred(view)
	var by_steps := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var all := Pieces.all()
	var step: Node2D = null
	for layer: int in Wood.LAYERS:
		for from in range(0, all.size(), PIECES_A_STEP):
			await root.get_tree().process_frame
			if by_steps and step != null:
				step.free()
			step = Node2D.new()
			view.add_child(step)
			_add_layer(step, layer, range(from, mini(from + PIECES_A_STEP, all.size())))
			if by_steps:
				view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not by_steps:
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i in BAKE_FRAMES:
		await root.get_tree().process_frame
	var image: Image = grab.call(view)
	view.queue_free()
	if image != null:
		# Reading back and handing on each take a while, so they get a picture each.
		await root.get_tree().process_frame
		texture = ImageTexture.create_from_image(image)
	done = true


## The tiles in rows under the finished name. A landed piece's tiles start on a whole px of the finished name, so that
## it lies there texel on pixel.
func _plan() -> void:
	var wide := maxi(MIN_WIDTH_PX, name_px.x)
	var next := Vector2i(0, name_px.y + GAP_PX)
	var row := 0
	for piece in Pieces.all():
		for kind: int in TILES:
			var scale := unit_px * (LIFTED_SIZE if is_lifted(kind) else 1.0)
			var home := origin_px + _place(piece, kind) * unit_px
			var box := _box(piece, scale)
			var corner := (home + box.position).floor()
			var px := Vector2i((home + box.end).ceil() - corner)
			if next.x + px.x > wide:
				next = Vector2i(0, next.y + row + GAP_PX)
				row = 0
			regions.append(Rect2i(next, px))
			offsets.append(corner - home)
			next.x += px.x + GAP_PX
			row = maxi(row, px.y)
	size_px = Vector2i(wide, next.y + row)


## What one piece's picture covers about its own place, at `scale` px a unit: turned, with its edge and its depth.
func _box(piece: Piece, scale: float) -> Rect2:
	var turn := Transform2D(piece.tilt, Vector2.ZERO)
	var out := Rect2(turn * piece.shape[0], Vector2.ZERO)
	for p in piece.shape:
		out = out.expand(turn * p)
	out = out.grow(Pieces.PX * Pieces.EDGE * 0.5)
	out.end.y += Pieces.PX * Pieces.DEPTH
	return Rect2(out.position * scale, out.size * scale).grow(1.0)


## Where a tile's piece lies when the name is finished.
func _place(piece: Piece, kind: int) -> Vector2:
	var shade := kind == SHADE or kind == LIFTED_SHADE
	return piece.home + (Pieces.SHADE_DROP * Pieces.PX if shade else Vector2.ZERO)


func _viewport() -> SubViewport:
	var view := SubViewport.new()
	view.size = size_px
	view.transparent_bg = true
	view.disable_3d = true
	view.msaa_2d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# Cleared before the first step only; each later one draws over it.
	view.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	return view


## One layer of some pieces, into the finished name and into their tiles.
func _add_layer(under: Node2D, layer: int, pieces: Array) -> void:
	for i: int in pieces:
		var piece := Pieces.all()[i]
		var still := Wood.new(piece, layer)
		still.transform = Transform2D(piece.tilt, Vector2.ONE * unit_px, 0.0, origin_px + _place(piece, layer) * unit_px)
		under.add_child(still)
		_add_tile(under, Wood.new(piece, layer), tile(i, layer))
		_add_tile(under, Wood.new(piece, layer), tile(i, LIFTED_SHADE if layer == Wood.SHADE else LIFTED))


func _add_tile(under: Node2D, wood: Wood, at: int) -> void:
	var scale := unit_px * (LIFTED_SIZE if is_lifted(at % TILES) else 1.0)
	var corner := Vector2(regions[at].position)
	wood.transform = Transform2D(wood.piece.tilt, Vector2.ONE * scale, 0.0, corner - offsets[at])
	under.add_child(wood)
