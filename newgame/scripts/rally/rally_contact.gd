## Soft contact: overlapping cars are pushed apart a little each step. Only positions move; headings and speeds are
## never touched, so nothing spins.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
## Closer than this two cars count as on the very same spot, with no direction between them.
const SAME_SPOT_TILES := 1e-9


## Pairs are taken in seat order, each seeing the pushes before it. `car_size` (1 to 0.5) shrinks the gap. A car in the
## air neither pushes nor is pushed.
static func separate_cars(cars: Array[RallyCar], car_size := 1.0) -> void:
	var min_gap := 2.0 * Rules.CAR_RADIUS_TILES * car_size
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			if not (cars[i].airborne() or cars[j].airborne()):
				_separate(cars[i], cars[j], min_gap)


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
