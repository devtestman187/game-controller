## The "+N" sign of one house in the moment after a game. In the wide view it stands right of the new floor; as the
## camera comes close to the house it grows, and stands on the side and at the height where it covers the least of the
## stars, prizes and toys seen there.
extends RefCounted

const House := preload("res://scripts/house/house.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Moment := preload("res://scripts/house/house_moment.gd")
const Style := preload("res://scripts/style.gd")

## Gold with an ink edge, this many px on a picture SCREEN_HIGH_PX high (players are as young as 6), and the edge's
## share of the text's size. Between wide houses there is room for large ones; between narrow ones (more than
## Sizes.WIDE_MOST houses) a larger one reaches into the next house.
const PLUS_WIDE_PX := 64
const PLUS_WIDE_EDGE_SHARE := 0.28
const PLUS_NARROW_PX := 54
const PLUS_NARROW_EDGE_SHARE := 0.16
const SCREEN_HIGH_PX := Layout.SCREEN_HIGH_PX
## Close up the text is a tenth of the picture high; its edge keeps the same share, so nothing jumps as it grows. The
## smaller sizes are for where that has no room: two winners far apart keep the camera nearly at the whole row.
const PLUS_CLOSE_PX: Array[int] = [108, 92, 76, 64, 54]
const GOLD := Color("#ffc41f")
## Where along its floor's height (0 the top) a close sign's middle may stand, the best first. No nearer the ends.
const LEVELS: Array[float] = [0.5, 0.65, 0.35, 0.75, 0.25]

var _index := 0
var _times: Moment
var _house: House
## The new floor: its node, where it stands at rest and how high it is.
var _floor: MeshInstance3D
var _rest := Vector3.ZERO
var _high := 0.0
var _label: Label
## The sign's side, height and text size close up.
var _left := false
var _level := LEVELS[0]
var _close_px := 0.0
var _px := 0.0
var _edge := 0.0


func _init(index: int, house: House, times: Moment) -> void:
	_index = index
	_house = house
	_times = times


## Takes floor `node`, standing at rest, `high` high; its sign says `stars` and goes into `layer`. Once.
func add(node: MeshInstance3D, high: float, stars: int, layer: Node) -> void:
	var s := node.get_viewport().get_visible_rect().size.y / SCREEN_HIGH_PX
	var wide := _house.writing_size().x >= HouseMesh.writing_size(Sizes.WIDE_MOST).x
	_px = (PLUS_WIDE_PX if wide else PLUS_NARROW_PX) * s
	_edge = PLUS_WIDE_EDGE_SHARE if wide else PLUS_NARROW_EDGE_SHARE
	_close_px = PLUS_CLOSE_PX[0] * s
	_floor = node
	_rest = node.position
	_high = high
	_label = Style.label("+%d" % stars, Style.number_font(), ceili(_px))
	_label.name = "Plus%d_0" % _index
	_label.add_theme_color_override("font_color", GOLD)
	_label.add_theme_color_override("font_outline_color", Style.INK)
	_label.visible = false
	layer.add_child(_label)
	_size(_px)


## The front of a house between its pillars, from the foundation's top to `top`, as `camera` sees it: where its stars
## and prizes are. `half` is half its width there.
static func front_px(camera: Camera3D, foot: Vector3, half: float, top: float) -> Rect2:
	var at := foot + Vector3(0, 0, Sizes.DEEP * 0.5)
	var out := Rect2(camera.unproject_position(at + Vector3(-half, Sizes.BASE_HIGH, 0)), Vector2.ZERO)
	for corner: Vector2 in [Vector2(half, Sizes.BASE_HIGH), Vector2(-half, top), Vector2(half, top)]:
		out = out.expand(camera.unproject_position(at + Vector3(corner.x, corner.y, 0)))
	return out


## Picks the sign's size, side and height close up, `camera` standing there: the largest size with a place that
## covers nothing of `taken`. `left_first` for the left one of two winners, whose other side faces the other.
func choose(camera: Camera3D, taken: Array[Rect2], left_first: bool) -> void:
	var s := camera.get_viewport().get_visible_rect().size.y / SCREEN_HIGH_PX
	for px in PLUS_CLOSE_PX:
		_close_px = maxf(px * s, _px)
		_size(_close_px)
		if _find_spot(camera, taken, left_first):
			break
	_size(_px)


# Takes for the sign, at the size it has, the first side and height that cover nothing, else those that cover the
# least; whether it covers nothing there.
func _find_spot(camera: Camera3D, taken: Array[Rect2], left_first: bool) -> bool:
	var view := camera.get_viewport().get_visible_rect()
	var least := INF
	for left: bool in [left_first, not left_first]:
		for level in LEVELS:
			var rect := Rect2(_at(camera, left, level, 1.0), _label.size)
			var covered := 0.0 if view.encloses(rect) else rect.get_area()
			for each in taken:
				covered += rect.intersection(each).get_area()
			if covered < least:
				least = covered
				_left = left
				_level = level
			if covered <= 0.0:
				return true
	return false


## Puts the sign beside its floor's front as `camera` sees it now; while it is hidden it stays where it was.
func place(camera: Camera3D, time_s: float) -> void:
	var near := _times.nearness(time_s) if _index in _times.close_ones() else 0.0
	var shown := _times.plus_shown(_index, 0, time_s)
	# A sign that changes its side fades out on one and in on the other: it never crosses its floor.
	if _left:
		shown *= absf(1.0 - 2.0 * near)
	_label.visible = shown > 0.0
	if shown > 0.0:
		_label.modulate.a = shown
		_label.position = _stand(camera, near)


## Where the sign is seen with `camera` standing there, `near` of the way to its close place.
func px_at(camera: Camera3D, near: float) -> Rect2:
	var at := _stand(camera, near)
	return Rect2(at, _label.size * _label.scale)


# Gives the sign its size `near` of the way close, and says where it then stands.
func _stand(camera: Camera3D, near: float) -> Vector2:
	# Grown by its scale on the way, and written at its close size once there, which is sharper.
	if near >= 1.0:
		_size(_close_px)
		_label.scale = Vector2.ONE
	else:
		_size(_px)
		_label.scale = Vector2.ONE * lerpf(1.0, _close_px / _px, near)
	return _at(camera, _left and near >= 0.5, lerpf(LEVELS[0], _level, near), near)


func hide() -> void:
	_label.visible = false


func drop() -> void:
	if is_instance_valid(_label):
		_label.free()


func _size(text_px: float) -> void:
	var px := ceili(text_px)
	var edge := ceili(px * _edge)
	if _label.get_theme_font_size("font_size") != px or _label.get_theme_constant("outline_size") != edge:
		_label.add_theme_font_size_override("font_size", px)
		_label.add_theme_constant_override("outline_size", edge)
	_label.size = _label.get_minimum_size()


# Where the sign stands; `near` takes its edge from its floor (wide) to all of the house's front (close).
func _at(camera: Camera3D, left: bool, level: float, near: float) -> Vector2:
	var side := -1.0 if left else 1.0
	# From the floor's pillar into the gap beside it: with 8 houses the gap alone is too narrow.
	var half := _floor.mesh.get_aabb().end.x - HouseMesh.PILLAR
	var foot := _house.global_position + _rest + Vector3(side * half, 0, Sizes.DEEP * 0.5)
	var low := camera.unproject_position(foot)
	var high := camera.unproject_position(foot + Vector3(0, _high, 0))
	var edge := minf(low.x, high.x) if left else maxf(low.x, high.x)
	if near > 0.0:
		var front := front_px(camera, _house.global_position, half, _rest.y + _high)
		edge = lerpf(edge, front.position.x if left else front.end.x, near)
	var size := _label.size * _label.scale
	var x := floorf(edge - size.x) if left else ceilf(edge)
	return Vector2(x, roundf(lerpf(high.y, low.y, level) - size.y * 0.5))
