## The left column's marks kept as one picture: their letters and icons take many draw calls, which a TV's frame has no
## room for, so they are drawn into a picture only when something on them changes, and the race draws that picture in one
## call. The picture starts at the screen's corner, so that a mark keeps the place it has on the screen.
extends TextureRect

## Times the picture was asked to be drawn anew.
var redraws := 0

var _view := SubViewport.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var blend := CanvasItemMaterial.new()
	# What a see-through viewport draws has its colors already weighed by their alpha.
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = blend
	_view.transparent_bg = true
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	texture = _view.get_texture()


## A mark that the picture shows; it says when it changes.
func take(mark: Control) -> void:
	_view.add_child(mark)
	mark.item_rect_changed.connect(redraw)
	mark.visibility_changed.connect(redraw)
	mark.connect("changed", redraw)


## end: the far corner of what the marks may cover, from the screen's corner.
func cover(end: Vector2) -> void:
	var wanted := Vector2i(end.ceil())
	if _view.size != wanted:
		_view.size = wanted
	size = Vector2(wanted)
	redraw()


func redraw() -> void:
	redraws += 1
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
