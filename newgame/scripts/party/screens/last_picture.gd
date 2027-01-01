## What the screen showed last, as a still picture over a page that can't be drawn whole yet. It takes no press.
extends TextureRect

## Reads the screen back, once and only at a change of pages; null where nothing is drawn. Tests replace it.
static var own_grab: Callable = func(view: Viewport) -> Image:
	return null if DisplayServer.get_name() == "headless" else view.get_texture().get_image()
static var grab: Callable = own_grab


func _init(image: Image) -> void:
	name = "LastPicture"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture = ImageTexture.create_from_image(image)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
