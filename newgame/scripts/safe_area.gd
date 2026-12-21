## The part of a viewport that a notch, rounded corners or a home bar don't cover, in viewport px.
extends RefCounted


## view: the viewport's size. safe and window: screen px, as DisplayServer gives them. An empty safe area or one
## outside the window says nothing, so the whole view is used.
static func within(view: Vector2, safe: Rect2, window: Rect2) -> Rect2:
	var seen := window.intersection(safe)
	if not seen.has_area():
		return Rect2(Vector2.ZERO, view)
	var ratio := view / window.size
	return Rect2((seen.position - window.position) * ratio, seen.size * ratio)


## The safe part of this viewport. fixed replaces it (tests); a viewport that is not a window has nothing over it.
static func of(viewport: Viewport, fixed: Variant) -> Rect2:
	if fixed != null:
		return fixed
	var view := viewport.get_visible_rect().size
	if not viewport is Window:
		return Rect2(Vector2.ZERO, view)
	var window := Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	return within(view, DisplayServer.get_display_safe_area(), window)
