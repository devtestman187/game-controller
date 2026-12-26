## The "+N" signs of one house in the moment after a game. In the wide view they stand right of their floors; as the
## camera comes close to the house they grow, and stand on the side and at the height where they cover the least of the
## stars, prizes and toys seen there.
extends RefCounted

const House := preload("res://scripts/house/house.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const Moment := preload("res://scripts/house/house_moment.gd")
const Style := preload("res://scripts/style.gd")

## Gold with an ink edge, this many px on a picture SCREEN_HIGH_PX high (players are as young as 6), and the edge's
## share of the text's size. Between wide houses there is room for large ones; between narrow ones (more than
## Sizes.WIDE_MOST houses) a larger one reaches into the next house.
const PLUS_WIDE_PX := 64
const PLUS_WIDE_EDGE_SHARE := 0.28
const PLUS_NARROW_PX := 54
const PLUS_NARROW_EDGE_SHARE := 0.16
const SCREEN_HIGH_PX := 1080.0
## Close up the text is a tenth of the picture high; its edge keeps the same share, so nothing jumps as it grows. The
## smaller sizes are for where that has no room: two winners far apart keep the camera nearly at the whole row.
const PLUS_CLOSE_PX: Array[int] = [108, 92, 76, 64, 54]
const GOLD := Color("#ffc41f")
## Where along its floor's height (0 the top) a close sign's middle may stand, the best first. No nearer the ends, so
## that the two signs of a double entry stay apart.
const LEVELS: Array[float] = [0.5, 0.65, 0.35, 0.75, 0.25]

var _index := 0
var _times: Moment
var _house: House
## The new floors, the lower first: each node, where it stands at rest and how high it is.
var _floors: Array[MeshInstance3D] = []
var _rest: Array[Vector3] = []
var _highs: Array[float] = []
var _labels: Array[Label] = []
## Each sign's side, height and text size close up.
var _left: Array[bool] = []
var _levels: Array[float] = []
var _close_px: Array[float] = []
var _px := 0.0
var _edge := 0.0


func _init(index: int, house: House, times: Moment) -> void:
	_index = index
	_house = house
	_times = times


## Takes floor `node`, standing at rest, `high` high; its sign says `stars` and goes into `layer`.
func add(node: MeshInstance3D, high: float, stars: int, layer: Node) -> void:
	var s := node.get_viewport().get_visible_rect().size.y / SCREEN_HIGH_PX
	var wide := _house.writing_size().x >= HouseMesh.writing_size(Sizes.WIDE_MOST).x
	_px = (PLUS_WIDE_PX if wide else PLUS_NARROW_PX) * s
	_edge = PLUS_WIDE_EDGE_SHARE if wide else PLUS_NARROW_EDGE_SHARE
	var out := Style.label("+%d" % stars, Style.number_font(), ceili(_px))
	out.name = "Plus%d_%d" % [_index, _floors.size()]
	out.add_theme_color_override("font_color", GOLD)
	out.add_theme_color_override("font_outline_color", Style.INK)
	out.visible = false
	layer.add_child(out)
	_size(out, ceili(_px), _edge)
	_floors.append(node)
	_rest.append(node.position)
	_highs.append(high)
	_labels.append(out)
	_left.append(false)
	_levels.append(LEVELS[0])
	_close_px.append(PLUS_CLOSE_PX[0] * s)


## The front of a house between its pillars, from the foundation's top to `top`, as `camera` sees it: where its stars
## and prizes are. `half` is half its width there.
static func front_px(camera: Camera3D, foot: Vector3, half: float, top: float) -> Rect2:
	var at := foot + Vector3(0, 0, Sizes.DEEP * 0.5)
	var out := Rect2(camera.unproject_position(at + Vector3(-half, Sizes.BASE_HIGH, 0)), Vector2.ZERO)
	for corner: Vector2 in [Vector2(half, Sizes.BASE_HIGH), Vector2(-half, top), Vector2(half, top)]:
		out = out.expand(camera.unproject_position(at + Vector3(corner.x, corner.y, 0)))
	return out


## Picks each sign's size, side and height close up, `camera` standing there: the largest size with a place that
## covers nothing of `taken`. `left_first` for the left one of two winners, whose other side faces the other.
func choose(camera: Camera3D, taken: Array[Rect2], left_first: bool) -> void:
	var s := camera.get_viewport().get_visible_rect().size.y / SCREEN_HIGH_PX
	for k in _labels.size():
		for px in PLUS_CLOSE_PX:
			_close_px[k] = maxf(px * s, _px)
			_size(_labels[k], ceili(_close_px[k]), _edge)
			if _find_spot(camera, k, taken, left_first):
				break
		_size(_labels[k], ceili(_px), _edge)


# Takes for sign `k`, at the size it has, the first side and height that cover nothing, else those that cover the
# least; whether it covers nothing there.
func _find_spot(camera: Camera3D, k: int, taken: Array[Rect2], left_first: bool) -> bool:
	var view := camera.get_viewport().get_visible_rect()
	var least := INF
	for left: bool in [left_first, not left_first]:
		for level in LEVELS:
			var rect := Rect2(_at(camera, k, left, level, 1.0), _labels[k].size)
			var covered := 0.0 if view.encloses(rect) else rect.get_area()
			for each in taken:
				covered += rect.intersection(each).get_area()
			if covered < least:
				least = covered
				_left[k] = left
				_levels[k] = level
			if covered <= 0.0:
				return true
	return false


## Puts each sign beside its floor's front as `camera` sees it now.
func place(camera: Camera3D, time_s: float) -> void:
	var near := _times.nearness(time_s) if _index in _times.close_ones() else 0.0
	for k in _labels.size():
		var label := _labels[k]
		var shown := _times.plus_shown(_index, k, time_s)
		# A sign that changes its side fades out on one and in on the other: it never crosses its floor.
		if _left[k]:
			shown *= absf(1.0 - 2.0 * near)
		label.visible = shown > 0.0
		label.modulate.a = shown
		label.position = _stand(camera, k, near)


## Where each sign is seen with `camera` standing there, `near` of the way to its close place.
func px_at(camera: Camera3D, near: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for k in _labels.size():
		var at := _stand(camera, k, near)
		out.append(Rect2(at, _labels[k].size * _labels[k].scale))
	return out


# Gives sign `k` its size `near` of the way close, and says where it then stands.
func _stand(camera: Camera3D, k: int, near: float) -> Vector2:
	var label := _labels[k]
	# Grown by its scale on the way, and written at its close size once there, which is sharper.
	if near >= 1.0:
		_size(label, ceili(_close_px[k]), _edge)
		label.scale = Vector2.ONE
	else:
		_size(label, ceili(_px), _edge)
		label.scale = Vector2.ONE * lerpf(1.0, _close_px[k] / _px, near)
	return _at(camera, k, _left[k] and near >= 0.5, lerpf(LEVELS[0], _levels[k], near), near)


func hide_all() -> void:
	for label in _labels:
		label.visible = false


func drop() -> void:
	for label in _labels:
		if is_instance_valid(label):
			label.free()
	_labels.clear()


static func _size(label: Label, px: int, edge: float) -> void:
	if label.get_theme_font_size("font_size") != px or label.get_theme_constant("outline_size") != ceili(px * edge):
		label.add_theme_font_size_override("font_size", px)
		label.add_theme_constant_override("outline_size", ceili(px * edge))
	label.size = label.get_minimum_size()


# Where sign `k` stands; `near` takes its edge from its floors (wide) to all of the house's front (close).
func _at(camera: Camera3D, k: int, left: bool, level: float, near: float) -> Vector2:
	var side := -1.0 if left else 1.0
	# From the floor's pillar into the gap beside it: with 8 houses the gap alone is too narrow.
	var half := _floors[k].mesh.get_aabb().end.x - HouseMesh.PILLAR
	var foot := _house.global_position + _rest[k] + Vector3(side * half, 0, Sizes.DEEP * 0.5)
	var low := camera.unproject_position(foot)
	var high := camera.unproject_position(foot + Vector3(0, _highs[k], 0))
	# Past the other new floor too: of two, one's sign may reach down or up to the other.
	var edge := low.x
	for other in _floors.size():
		var bottom := foot + _rest[other] - _rest[k]
		for corner: Vector3 in [bottom, bottom + Vector3(0, _highs[other], 0)]:
			var x := camera.unproject_position(corner).x
			edge = minf(edge, x) if left else maxf(edge, x)
	if near > 0.0:
		var top := _rest[_rest.size() - 1].y + _highs[_highs.size() - 1]
		var front := front_px(camera, _house.global_position, half, top)
		edge = lerpf(edge, front.position.x if left else front.end.x, near)
	var size := _labels[k].size * _labels[k].scale
	var x := floorf(edge - size.x) if left else ceilf(edge)
	return Vector2(x, roundf(lerpf(high.y, low.y, level) - size.y * 0.5))
