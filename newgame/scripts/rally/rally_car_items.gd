## What one car has taken and which slow effect it is under. Call `update` after the car moved, and `lap_started` when
## the car begins a lap.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyItems := preload("res://scripts/rally/rally_items.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## Kept off the room a car has before an item, so that rounding can never pass over a touch.
const CLEAR_SLACK_TILES := 1e-6

var car: RallyCar
## Times the items have been looked through; the test of the skip reads it.
var scans := 0

var _world: RallyItems
## Where the car was at the last look, and how far from there it can go without reaching an item.
var _clear_x := 0.0
var _clear_y := 0.0
var _clear_tiles := 0.0
# Indexes in track item order.
var _taken: Array[int] = []
var _inside: Array[int] = []
# _taken sorted, made again only after a change: it is read every picture and every driver step.
var _sorted: Array[int] = []
var _sorted_is_old := true
var _last_rabbit_hit := -1
var _slow := 1.0
var _slow_s := 0.0
# Events of the current update.
var _events: Array[RallyCar.Event] = []


func _init(of_car: RallyCar, world: RallyItems) -> void:
	car = of_car
	_world = world


## Indexes, sorted, of the bolts, shields and cones this car has taken this lap.
## The list is read-only and the same one until the car takes something or a lap begins.
func taken_items() -> Array[int]:
	if _sorted_is_old:
		_sorted = _taken.duplicate()
		_sorted.sort()
		_sorted.make_read_only()
		_sorted_is_old = false
	return _sorted


## The current slow factor, 1 when none.
func slow_factor() -> float:
	return _slow if _slow_s > 0.0 else 1.0


func slow_remaining() -> float:
	return _slow_s


## A new lap begins: bolts, shields and cones come back for this car.
func lap_started() -> void:
	_taken.clear()
	_sorted_is_old = true
	car.bolts_this_lap = 0


## Starts a slow. Slows never stack: the strongest factor (the lowest) wins and the longer remaining time wins, each on
## its own, and the pair runs as one effect.
func apply_slow(factor: float, seconds: float) -> void:
	_slow = minf(_slow, factor) if _slow_s > 0.0 else factor
	_slow_s = maxf(_slow_s, seconds)


## Checks pickups and hits for a step of `dt` that ends at the sim time `time`. Returns what it did to the car:
## PAD_BOOST on a pad entered. A car in the air touches nothing; a slow it took off with still runs out.
func update(dt: float, time: float, back_half: bool) -> Array[RallyCar.Event]:
	_events.clear()
	if _slow_s > 0.0:
		_slow_s = maxf(0.0, _slow_s - dt)
	if not car.airborne():
		_check_items(back_half)
		_check_rabbit(time)
	car.speed_scale = slow_factor()
	return _events.duplicate()


func _check_items(back_half: bool) -> void:
	# Beyond the widest reach an item cannot be touched, and with the car inside none there is nothing to leave: most
	# items in most steps, passed over before any other work.
	var widest := maxf(Rules.ITEM_PICKUP_RADIUS_TILES, Rules.SHIELD_RADIUS_BACK_HALF_TILES) * _world.car_size
	var positions := _world.positions
	var x := car.x
	var y := car.y
	# Still nearer to where the items were last looked through than any item was then from coming into reach: by the
	# straight line, every item is still out of reach, however the road winds.
	var moved_x := x - _clear_x
	var moved_y := y - _clear_y
	if moved_x * moved_x + moved_y * moved_y < _clear_tiles * _clear_tiles:
		return
	scans += 1
	var nearest := INF
	for i in positions.size():
		var at := positions[i]
		var away := (x - at.x) * (x - at.x) + (y - at.y) * (y - at.y)
		nearest = minf(nearest, away)
		var far := away >= widest * widest
		# Also while the car is on another item: a far one it is not inside has nothing to enter or leave.
		if far and (_inside.is_empty() or not _inside.has(i)):
			continue
		if not _world.is_present(i):
			continue
		var kind := _world.track.items[i].kind
		var inside := _is_inside(i, kind, back_half)
		var entered := inside and not _inside.has(i)
		if not inside:
			_inside.erase(i)
		elif entered:
			_inside.append(i)
		if inside and not _taken.has(i):
			_touch(i, kind, entered)
	# A car inside an item is nearer to it than the widest reach, so this is then below zero and nothing is passed over.
	_clear_x = x
	_clear_y = y
	_clear_tiles = maxf(0.0, sqrt(nearest) - widest - CLEAR_SLACK_TILES)


func _is_inside(index: int, kind: ItemSpec.Kind, back_half: bool) -> bool:
	var at := _world.positions[index]
	var dx := car.x - at.x
	var dy := car.y - at.y
	var reach := Rules.ITEM_PICKUP_RADIUS_TILES
	if kind == ItemSpec.Kind.SHIELD and back_half:
		reach = Rules.SHIELD_RADIUS_BACK_HALF_TILES
	reach *= _world.car_size
	return dx * dx + dy * dy < reach * reach


# `entered` is true on the first step inside; pads and puddles act only then.
func _touch(index: int, kind: ItemSpec.Kind, entered: bool) -> void:
	match kind:
		ItemSpec.Kind.PAD:
			if entered:
				car.grant_boost(Rules.PAD_BOOST_S)
				_events.append(RallyCar.Event.PAD_BOOST)
		ItemSpec.Kind.PUDDLE:
			if entered and not _absorbed():
				var share := Rules.PUDDLE_DRIFTING_FACTOR if car.drifting() else 1.0
				apply_slow(1.0 - Rules.PUDDLE_SPEED_LOSS * share, Rules.PUDDLE_S)
		ItemSpec.Kind.BOLT:
			_take_bolt(index)
		ItemSpec.Kind.SHIELD:
			if not car.has_shield:
				_take(index)
				car.has_shield = true
		ItemSpec.Kind.CONE:
			_take(index)
			if not _absorbed():
				apply_slow(1.0 - Rules.CONE_SPEED_LOSS, Rules.CONE_S)


func _take(index: int) -> void:
	_taken.append(index)
	_sorted_is_old = true


func _take_bolt(index: int) -> void:
	_take(index)
	car.bolts += 1
	car.bolts_this_lap += 1
	if car.bolts % Rules.BOLTS_PER_BOOST == 0:
		car.grant_boost(Rules.BOLT_BOOST_S)


# Each crossing hits a car at most once.
func _check_rabbit(time: float) -> void:
	var k := _world.rabbit.active_index_at(time)
	if k < 0 or k == _last_rabbit_hit:
		return
	var track := _world.track
	var length := track.length()
	var delta := fposmod(track.nearest_progress(car.x, car.y) - track.rabbit_progress, length)
	if delta > length / 2.0:
		delta -= length
	if absf(delta) >= Rules.RABBIT_HIT_HALF_LENGTH_TILES * _world.car_size:
		return
	_last_rabbit_hit = k
	if not _absorbed():
		apply_slow(1.0 - Rules.RABBIT_SPEED_LOSS, Rules.RABBIT_SLOW_S)


# A shield takes the hit and pops. Walls never call this.
func _absorbed() -> bool:
	if not car.has_shield:
		return false
	car.has_shield = false
	return true
