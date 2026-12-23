## The cars' contact of one step. Without the bump setting it is today's soft push alone. With it, a pair that touches at
## more than a gentle closing speed hops apart, in place of the soft push while the hop runs. Only positions move:
## headings and speeds are never touched. Keeps each pair's hop and pause between steps.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyContact := preload("res://scripts/rally/rally_contact.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## Float slack when a hop or a pause is meant to end exactly on a step.
const TIMER_SLACK_S := 1e-9
## A car stopped at the wall margin stays this far inside it, so that the steering help does not take it for scraping.
const INSIDE_MARGIN_TILES := 1e-6
## Halvings that find how far a stopped move may go: a quarter tile comes down to under a millionth.
const HALVINGS := 18


## One pair's bump: how long until it may bump again, what is left of its hop, and the whole way each car hops.
class Hop extends RefCounted:
	var a_id: String
	var b_id: String
	var pause_left_s := Rules.BUMP_PAUSE_S
	var slide_left_s := Rules.BUMP_SLIDE_S
	var way_a: RallyVec
	var way_b: RallyVec


var _track: RallyTrack
var _settings: RallySettings
## The computer cars' ids: no contact with one may take a player back.
var _computers: Array[String]
var _away: Dictionary[String, bool] = {}
var _hops: Dictionary[String, Hop] = {}
## The hops whose cars were still moving when this step began: nearly always none.
var _sliding: Array[Hop] = []
## The track's cells from which a ramp's side can be met (RallyTrack.cells_reaching); made at the first question.
var _ramp_cells := PackedByteArray()


func _init(track: RallyTrack, settings: RallySettings, computers: Array[String]) -> void:
	_track = track
	_settings = settings
	_computers = computers


## While a player is away the computer drives their car, so for the bump it is a computer car.
func set_away(id: String, away: bool) -> void:
	_away[id] = away


## Moves the running cars apart and returns a BUMP event for each bumper, pairs in seat order.
func step(dt: float, cars: Array[RallyCar]) -> Array[RallySimEvent]:
	var events: Array[RallySimEvent] = []
	if not _settings.bump:
		RallyContact.separate_cars(cars, _settings.car_size)
		return events
	_end_pauses(dt)
	# A pair apart with no hop under way has nothing to do; most pairs in most steps.
	var gap := 2.0 * Rules.CAR_RADIUS_TILES * _settings.car_size
	for i in cars.size():
		var a := cars[i]
		for j in range(i + 1, cars.size()):
			var b := cars[j]
			var dx := b.x - a.x
			var dy := b.y - a.y
			if sqrt(dx * dx + dy * dy) < gap or (not _sliding.is_empty() and _slides(a.id, b.id)):
				events.append_array(_touch(dt, a, b))
	return events


func _end_pauses(dt: float) -> void:
	_sliding.clear()
	if _hops.is_empty():
		return
	for key: String in _hops.keys():
		var hop := _hops[key]
		hop.pause_left_s -= dt
		if hop.pause_left_s <= TIMER_SLACK_S:
			_hops.erase(key)
		elif hop.slide_left_s > TIMER_SLACK_S:
			_sliding.append(hop)


func _slides(a_id: String, b_id: String) -> bool:
	for hop in _sliding:
		if hop.a_id == a_id and hop.b_id == b_id:
			return true
	return false


func _touch(dt: float, a: RallyCar, b: RallyCar) -> Array[RallySimEvent]:
	var key := "%s|%s" % [a.id, b.id]
	var hop: Hop = _hops.get(key)
	var events: Array[RallySimEvent] = []
	if a.airborne() or b.airborne():
		if hop != null:
			hop.slide_left_s = 0.0
		return events
	if hop == null:
		events = _bump(a, b, key)
		hop = _hops.get(key)
	if hop != null and hop.slide_left_s > TIMER_SLACK_S:
		var share := minf(dt, hop.slide_left_s) / Rules.BUMP_SLIDE_S
		hop.slide_left_s -= dt
		_move(a, b, hop.way_a.x * share, hop.way_a.y * share)
		_move(b, a, hop.way_b.x * share, hop.way_b.y * share)
	else:
		_soft_push(a, b)
	return events


# Starts a hop when the two overlap and close fast enough.
func _bump(a: RallyCar, b: RallyCar, key: String) -> Array[RallySimEvent]:
	var events: Array[RallySimEvent] = []
	var dx := b.x - a.x
	var dy := b.y - a.y
	var dist := sqrt(dx * dx + dy * dy)
	if dist >= 2.0 * Rules.CAR_RADIUS_TILES * _settings.car_size:
		return events
	# On the very same spot the pair parts sideways, as the soft push does.
	var same := dist < RallyContact.SAME_SPOT_TILES
	var nx := -sin(a.heading) if same else dx / dist
	var ny := cos(a.heading) if same else dy / dist
	# Each car's share of the closing speed: how fast it moves toward the other.
	var from_a := a.speed * (cos(a.heading) * nx + sin(a.heading) * ny)
	var from_b := -b.speed * (cos(b.heading) * nx + sin(b.heading) * ny)
	if from_a + from_b <= Rules.BUMP_MIN_CLOSING_TILES_PER_S:
		return events
	var hop := Hop.new()
	hop.a_id = a.id
	hop.b_id = b.id
	hop.way_a = _way(a, -nx, -ny)
	hop.way_b = _way(b, nx, ny)
	_hops[key] = hop
	if from_a >= from_b - Rules.BUMP_BOTH_WITHIN_TILES_PER_S:
		events.append(_event(a, b))
	if from_b >= from_a - Rules.BUMP_BOTH_WITHIN_TILES_PER_S:
		events.append(_event(b, a))
	return events


func _event(bumper: RallyCar, bumped: RallyCar) -> RallySimEvent:
	var event := RallySimEvent.new(bumper.id, RallyCar.Event.BUMP)
	event.other_id = bumped.id
	return event


# A car's whole hop, away from the other along (nx, ny): half the pair's way, its forward part capped.
func _way(car: RallyCar, nx: float, ny: float) -> RallyVec:
	var half := Rules.BUMP_APART_TILES / 2.0
	var hx := cos(car.heading)
	var hy := sin(car.heading)
	var over := maxf(0.0, half * (nx * hx + ny * hy) - Rules.BUMP_MAX_GAIN_TILES)
	return RallyVec.new(half * nx - over * hx, half * ny - over * hy)


# Today's push for this pair alone, then held to the same limits as a hop.
func _soft_push(a: RallyCar, b: RallyCar) -> void:
	var a_was := RallyVec.new(a.x, a.y)
	var b_was := RallyVec.new(b.x, b.y)
	RallyContact.separate_cars([a, b] as Array[RallyCar], _settings.car_size)
	var a_way := RallyVec.new(a.x - a_was.x, a.y - a_was.y)
	var b_way := RallyVec.new(b.x - b_was.x, b.y - b_was.y)
	a.x = a_was.x
	a.y = a_was.y
	b.x = b_was.x
	b.y = b_was.y
	_move(a, b, a_way.x, a_way.y)
	_move(b, a, b_way.x, b_way.y)


# Moves a car by (dx, dy) as far as it may go: a player is not taken back by a computer car, and nobody is put into the
# wall margin or onto a ramp from its side.
func _move(car: RallyCar, other: RallyCar, dx: float, dy: float) -> void:
	if _computer_drives(other.id) and not _computer_drives(car.id):
		var back := minf(0.0, dx * cos(car.heading) + dy * sin(car.heading))
		dx -= back * cos(car.heading)
		dy -= back * sin(car.heading)
	var reached := 1.0
	# The car's own distance, once: the halvings of a stopped move would search for it again and again.
	var out := _track.distance_to_centerline(car.x, car.y)
	if not _allowed(car, car.x + dx, car.y + dy, out):
		# Every spot the halving asks about lies on this move, so only its few segments need measuring.
		_track.narrow(car.x, car.y, car.x + dx, car.y + dy)
		var low := 0.0
		# A push out from past the wall margin, as of a car scraping the wall: every halving would be refused.
		if not _track.leaves(car.x, car.y, dx, dy, maxf(_edge(), out)):
			for i in HALVINGS:
				var middle := (low + reached) / 2.0
				if _allowed(car, car.x + dx * middle, car.y + dy * middle, out):
					low = middle
				else:
					reached = middle
		reached = low
		_track.widen()
	car.x += dx * reached
	car.y += dy * reached


func _computer_drives(id: String) -> bool:
	return _computers.has(id) or _away.get(id, false)


## The farthest from the centerline a push may take a car that is inside it.
func _edge() -> float:
	return _track.road_width / 2.0 - Rules.WALL_SCRAPE_MARGIN_TILES - INSIDE_MARGIN_TILES


func _allowed(car: RallyCar, to_x: float, to_y: float, car_out: float) -> bool:
	var edge := _edge()
	var out := _track.distance_to_centerline(to_x, to_y)
	# A car already past the margin may not be moved farther out.
	if out > edge and out > car_out:
		return false
	return not (_settings.ramps and _enters_ramp(car, to_x, to_y))


# True when the move takes a car from the other half of the road onto a ramp's half beside the ramp.
func _enters_ramp(car: RallyCar, to_x: float, to_y: float) -> bool:
	# Told from the place alone, with no search: the halvings of a stopped move ask this up to HALVINGS times.
	if _ramp_cells.is_empty():
		var lips := PackedFloat64Array()
		for ramp in _track.ramps:
			lips.append(ramp.lip_progress)
		_ramp_cells = _track.cells_reaching(lips, Rules.BUMP_RAMP_LONG_TILES)
	if not _track.reaches(_ramp_cells, to_x, to_y):
		return false
	var there := _track.nearest_progress(to_x, to_y)
	for ramp in _track.ramps:
		var to_lip := fposmod(ramp.lip_progress - there, _track.length())
		if to_lip > Rules.BUMP_RAMP_LONG_TILES:
			continue
		if (_track.lateral_offset(to_x, to_y) * ramp.side > 0.0
				and _track.lateral_offset(car.x, car.y) * ramp.side <= 0.0):
			return true
	return false
