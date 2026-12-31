## Soft contact: overlapping cars are pushed apart a little each step. Only positions move; headings and speeds are
## never touched, so nothing spins.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const PushEdge := preload("res://scripts/rally/rally_push_edge.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
## Closer than this two cars count as on the very same spot, with no direction between them.
const SAME_SPOT_TILES := 1e-9


## Where two cars' bodies are in each other: how deep, in tiles, and the way from the first to the second.
class Touch extends RefCounted:
	var depth: float
	var away: Vector2


## The bodies are capsules along the noses (rally_rules.gd), shrunk by `car_size`. Null when they are apart.
static func touch(a: RallyCar, b: RallyCar, car_size: float) -> Touch:
	var radius := Rules.CAR_CONTACT_HALF_WIDE_TILES * car_size
	var half := Rules.CAR_CONTACT_HALF_LONG_TILES * car_size - radius
	var a_axis := Vector2.from_angle(a.heading) * half
	var b_axis := Vector2.from_angle(b.heading) * half
	var at_a := Vector2(a.x, a.y)
	var at_b := Vector2(b.x, b.y)
	var on := Geometry2D.get_closest_points_between_segments(at_a - a_axis, at_a + a_axis, at_b - b_axis,
			at_b + b_axis)
	var apart := on[0].distance_to(on[1])
	if apart >= 2.0 * radius:
		return null
	var out := Touch.new()
	out.depth = 2.0 * radius - apart
	# Spines that lie on each other or cross give no way apart: from middle to middle then, and on the very same
	# spot the first car's right.
	var middles := at_b - at_a
	if apart > SAME_SPOT_TILES:
		out.away = (on[1] - on[0]) / apart
	elif middles.length() > SAME_SPOT_TILES:
		out.away = middles.normalized()
	else:
		out.away = Vector2.from_angle(a.heading + PI / 2.0)
	return out


## Pairs are taken in seat order, each seeing the pushes before it. `car_size` (1 to 0.5) shrinks the gap. A car in the
## air neither pushes nor is pushed. With a `track`, a push stops at its road's edge (rally_push_edge.gd) where it has
## soft edges; loop_a keeps today's push.
static func separate_cars(cars: Array[RallyCar], car_size := 1.0, track: RallyTrack = null) -> void:
	var min_gap := 2.0 * Rules.CAR_RADIUS_TILES * car_size
	var held := track != null and PushEdge.RallyEdges.of(track) != null
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			if cars[i].airborne() or cars[j].airborne():
				continue
			if held:
				_separate_held(track, cars[i], cars[j], min_gap)
			else:
				_separate(cars[i], cars[j], min_gap)


static func _separate_held(track: RallyTrack, a: RallyCar, b: RallyCar, min_gap: float) -> void:
	var a_x := a.x
	var a_y := a.y
	var b_x := b.x
	var b_y := b.y
	_separate(a, b, min_gap)
	PushEdge.hold(track, a, a_x, a_y)
	PushEdge.hold(track, b, b_x, b_y)


static func _separate(a: RallyCar, b: RallyCar, min_gap: float) -> void:
	var dx := b.x - a.x
	var dy := b.y - a.y
	var dist := sqrt(dx * dx + dy * dy)
	if dist >= min_gap:
		return
	# On the very same spot split sideways, along the first car's right.
	var same := dist < SAME_SPOT_TILES
	var nx := -sin(a.heading) if same else dx / dist
	var ny := cos(a.heading) if same else dy / dist
	var push := (min_gap - dist) * Rules.CONTACT_SEPARATION_SHARE / 2
	a.x -= nx * push
	a.y -= ny * push
	b.x += nx * push
	b.y += ny * push
