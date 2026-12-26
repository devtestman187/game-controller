## Fits the title's camera so that the street stands between the name and the buttons: a level camera that looks a
## little from the side, its picture shifted down over the street (a frustum offset), as near as it can be.
extends RefCounted

const FOV_DEG := 30.0
const YAW_DEG := 12.75
## The camera's height: low enough that the road, which is nearer and lower than the towers, costs them little size.
const EYE := 4.5
## Room kept to the name, the buttons and the sides, as shares of the screen.
const MARGIN_Y := 0.012
const MARGIN_X := 0.012
## Of the room left over, the share above the towers: the rest is under the cars.
const SPARE_ABOVE := 0.85
const NEAREST := 10.0
const FARTHEST := 400.0


## `band` is the room on the screen, in shares of its width and height (0 to 1): from the name's foot to the buttons'
## top, between the safe area's sides. `high` are the points that must stay under its top, `low` those that must stay
## over its foot; all of them stay between its sides. `aspect` is the screen's width by its height.
static func frame(camera: Camera3D, aspect: float, band: Rect2, high: PackedVector3Array,
		low: PackedVector3Array) -> void:
	var size := tan(deg_to_rad(FOV_DEG) * 0.5) * 2.0
	var basis := Basis(Vector3.UP, deg_to_rad(YAW_DEG))
	var target := Vector3(0, EYE, 0)
	var back := basis.inverse()
	var top := band.position.y + MARGIN_Y
	var bottom := band.end.y - MARGIN_Y
	var left := band.position.x + MARGIN_X
	var right := band.end.x - MARGIN_X
	var near := NEAREST
	var far := FARTHEST
	var all := high.duplicate()
	all.append_array(low)
	# The nearest distance at which both fit: farther is always smaller.
	for i in 30:
		var at := (near + far) * 0.5
		var up := _spread(back, target, at, high, 1)
		var down := _spread(back, target, at, low, 1)
		var side := _spread(back, target, at, all, 0)
		if up.y - down.x <= size * (bottom - top) and side.y - side.x <= size * aspect * (right - left):
			far = at
		else:
			near = at
	var highest := _spread(back, target, far, high, 1).y
	var lowest := _spread(back, target, far, low, 1).x
	var across := _spread(back, target, far, all, 0)
	var shift_y := lerpf(highest - size * (0.5 - top), lowest - size * (0.5 - bottom), SPARE_ABOVE)
	var shift_x := (across.x + across.y) * 0.5 - ((left + right) * 0.5 - 0.5) * size * aspect
	camera.transform = Transform3D(basis, target + basis * Vector3(0, 0, far))
	camera.set_frustum(size, Vector2(shift_x, shift_y), 1.0, 600.0)


# The least and most of the points' slope from the camera's axis, sideways (axis 0) or upward (axis 1).
static func _spread(back: Basis, target: Vector3, distance: float, points: PackedVector3Array, axis: int) -> Vector2:
	var least := INF
	var most := -INF
	for point in points:
		var q := back * (point - target)
		var slope := q[axis] / maxf(distance - q.z, 1.0)
		least = minf(least, slope)
		most = maxf(most, slope)
	return Vector2(least, most)
