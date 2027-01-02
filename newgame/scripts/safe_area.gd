## The part of a viewport that a notch, rounded corners or a home bar don't cover, in viewport px.
extends RefCounted

## The band's height as a share of its width: 5 to 8, between a phone's shape and an iPad's.
const UPRIGHT_HIGH := 0.625


## view: the viewport's size. safe and window: screen px, as DisplayServer gives them. An empty safe area or one
## outside the window says nothing, so the whole view is used.
static func within(view: Vector2, safe: Rect2, window: Rect2) -> Rect2:
	var seen := window.intersection(safe)
	if not seen.has_area():
		return Rect2(Vector2.ZERO, view)
	var ratio := view / window.size
	return Rect2((seen.position - window.position) * ratio, seen.size * ratio)


## The part of this viewport the pages are laid out in: the safe part, and of an upright one a landscape band.
## fixed replaces the safe part (tests); a viewport that is not a window has nothing over it.
static func of(viewport: Viewport, fixed: Variant) -> Rect2:
	return _landscape(_uncovered(viewport, fixed))


## An iPad can give an upright window or half a screen. The pages are made for landscape, so there they get a band in
## the middle of it, and the paper above and below stays bare.
static func _landscape(area: Rect2) -> Rect2:
	if area.size.y <= area.size.x:
		return area
	var high := area.size.x * UPRIGHT_HIGH
	return Rect2(area.position.x, area.position.y + (area.size.y - high) / 2.0, area.size.x, high)


static func _uncovered(viewport: Viewport, fixed: Variant) -> Rect2:
	if fixed != null:
		return fixed
	var view := viewport.get_visible_rect().size
	if not viewport is Window:
		return Rect2(Vector2.ZERO, view)
	var window := Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	return within(view, DisplayServer.get_display_safe_area(), window)
