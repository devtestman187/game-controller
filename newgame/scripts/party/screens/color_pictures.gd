## Draws the pictures of the color sets for "Colorblind mode", one set after another, a toy a frame, so that opening
## the page does not stop. A drawn picture is kept for the next opening; the scene that drew it is thrown away.
extends Node

## One set's picture was drawn and is in `kept`.
signal made(set_number: int)

const Scene := preload("res://scripts/party/screens/color_scene.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## The frames a scene is left in the tree before it is read back: it is drawn at the end of the first.
const DRAW_FRAMES := 2
const SETS := PlayerColors.BLUE_YELLOW + 1

## By set number.
static var kept: Dictionary[int, Texture2D] = {}
## Reads a drawn scene back; null where nothing can be drawn.
static var grab: Callable = func(view: SubViewport) -> Image: return view.get_texture().get_image()

## The set number being drawn.
var _at := 0
## The toys of that set whose meshes are built.
var _readied := 0
var _view: SubViewport
var _waited := 0


func _process(_delta: float) -> void:
	if _view != null:
		_waited += 1
		if _waited >= DRAW_FRAMES:
			_take()
		return
	while _at < SETS and kept.has(_at):
		_at += 1
	if _at == SETS:
		set_process(false)
		return
	if _readied < PlayerColors.all().size():
		Scene.ready_toy(_at, _readied)
		_readied += 1
		return
	_view = Scene.build(_at)
	_waited = 0
	add_child(_view)


func _take() -> void:
	var image: Image = grab.call(_view)
	if image != null:
		# The picture is shown smaller than it was drawn: without these its edges would shimmer.
		image.generate_mipmaps()
		kept[_at] = ImageTexture.create_from_image(image)
		made.emit(_at)
	_view.queue_free()
	_view = null
	_at += 1
	_readied = 0
