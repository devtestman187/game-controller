## The cars' contact of one step. Without the bump setting it is today's soft push alone. With it, cars bump by the
## shape of their bodies (rally_contact.gd): what overlaps sideways parts in a few small steps, a car that runs into one
## ahead slides past it, and the one ahead is nudged on a little. A pair that touches at more than a gentle closing
## speed also hops apart. Nobody is taken back along their way or pushed past the road's edge, and headings and speeds
## are never touched. With a kick strength (rally_kick.gd) a hard bump also throws the car that is hit, as far as the
## gravel, and slows the one that ran in for a moment. Keeps each pair's hop, pause and nudge between steps.
## Places are 64-bit, as all the rules' are. The pushes here and in rally_contact.gd are worked out in the engine's
## 32-bit Vector2 and then added to them, and a pair's reach is asked once in each. One device runs a race, so that is
## safe; but every recorded race holds these exact numbers, so neither side is to be turned into the other.
extends RefCounted

const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyContact := preload("res://scripts/rally/rally_contact.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const Kicks := preload("res://scripts/rally/rally_kick.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const PushEdge := preload("res://scripts/rally/rally_push_edge.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## Float slack when a hop or a pause is meant to end exactly on a step.
const TIMER_SLACK_S := 1e-9
## Where a push stops, and how finely that is found: the same for the soft push and the hop.
const INSIDE_MARGIN_TILES := PushEdge.INSIDE_MARGIN_TILES
const HALVINGS := PushEdge.HALVINGS
## What a car could not be moved is given to the other one from this much on.
const LEFT_OVER_TILES := 1e-6


## One pair's bump: how long until it may bump again, what is left of its hop, and the whole way each car hops.
class Hop extends RefCounted:
	var a_id: String
	var b_id: String
	var pause_left_s := Rules.BUMP_PAUSE_S
	var slide_left_s := Rules.BUMP_SLIDE_S
	var way_a: RallyVec
	var way_b: RallyVec


## How a touching pair lies, told along the way they head: how far the second is to the right and ahead of the first.
class Lie extends RefCounted:
	var along: Vector2
	var right: Vector2
	var aside: float
	var ahead: float


var _track: RallyTrack
var _settings: RallySettings
var _hops: Dictionary[String, Hop] = {}
## The hops whose cars were still moving when this step began: nearly always none.
var _sliding: Array[Hop] = []
## How far each pair's front car has been nudged on since the two were last apart.
var _nudged: Dictionary[String, float] = {}
## How much farther this step's contact may move each car it has moved already, there and back added up.
var _left: Dictionary[String, float] = {}
## The cars this step's contact has found stopped by the road's edge or a ramp: asking again costs a search each time.
var _stopped: Dictionary[String, bool] = {}
var _step_s := 0.0
## The track's cells from which a ramp's side can be met (RallyTrack.cells_reaching); made at the first question.
var _ramp_cells := PackedByteArray()
var _kicks: Kicks


func _init(track: RallyTrack, settings: RallySettings) -> void:
	_track = track
	_settings = settings
	_kicks = Kicks.new(settings.kick_strength)


## Moves the running cars apart and returns a BUMP event for each bumper, pairs in seat order.
func step(dt: float, cars: Array[RallyCar]) -> Array[RallySimEvent]:
	var events: Array[RallySimEvent] = []
	if not _settings.bump:
		RallyContact.separate_cars(cars, _settings.car_size, _track)
		return events
	_end_pauses(dt)
	_left.clear()
	_stopped.clear()
	_step_s = dt
	_throw(dt, cars)
	# A pair apart with no hop under way has nothing to do; most pairs in most steps.
	var reach := 2.0 * Rules.CAR_CONTACT_HALF_LONG_TILES * _settings.car_size
	for i in cars.size():
		var a := cars[i]
		for j in range(i + 1, cars.size()):
			var b := cars[j]
			var dx := b.x - a.x
			var dy := b.y - a.y
			if sqrt(dx * dx + dy * dy) < reach or (not _sliding.is_empty() and _slides(a.id, b.id)):
				events.append_array(_touch(dt, a, b))
	_settle(dt, cars, reach)
	return events


# The kicks under way, before the pairs are looked at: who is thrown into a third car is parted from it in this step.
# A throw is no part of the step's contact limit.
func _throw(dt: float, cars: Array[RallyCar]) -> void:
	if _settings.kick_strength <= 0.0:
		return
	_kicks.pass_time(dt, cars)
	for car in cars:
		if _kicks.throws(car.id):
			_go(car, _forward(car, _kicks.take(dt, car)), true)


# Parting one pair can push a car into a third: what that leaves is parted again, with no new hop or event.
func _settle(dt: float, cars: Array[RallyCar], reach: float) -> void:
	for again in Rules.CONTACT_MORE_PASSES:
		var parted := false
		for i in cars.size():
			var a := cars[i]
			for j in range(i + 1, cars.size()):
				var b := cars[j]
				if a.airborne() or b.airborne() or Vector2(b.x - a.x, b.y - a.y).length() >= reach:
					continue
				if _is_done(a) and _is_done(b):
					continue
				var touch := RallyContact.touch(a, b, _settings.car_size)
				if touch != null:
					_part(dt, a, b, touch)
					parted = true
		if not parted:
			return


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
	var touch := RallyContact.touch(a, b, _settings.car_size)
	if hop == null and touch != null:
		events = _bump(a, b, touch)
		hop = _hops.get(key)
	if hop != null and hop.slide_left_s > TIMER_SLACK_S:
		var share := minf(dt, hop.slide_left_s) / Rules.BUMP_SLIDE_S
		hop.slide_left_s -= dt
		_move(a, Vector2(hop.way_a.x, hop.way_a.y) * share)
		_move(b, Vector2(hop.way_b.x, hop.way_b.y) * share)
		touch = RallyContact.touch(a, b, _settings.car_size)
	if touch == null:
		# Within the pair's pause a new touch is the same run-in: it gets no second nudge.
		if hop == null:
			_nudged.erase(key)
	else:
		# Cars that stay against each other bump once: the pair's next bump waits until they have been apart.
		if hop != null:
			hop.pause_left_s = maxf(hop.pause_left_s, Rules.BUMP_APART_AGAIN_S)
		_part(dt, a, b, touch)
	return events


# Starts a hop when the two close fast enough.
func _bump(a: RallyCar, b: RallyCar, touch: RallyContact.Touch) -> Array[RallySimEvent]:
	var events: Array[RallySimEvent] = []
	var n := touch.away
	# Each car's share of the closing speed: how fast it moves toward the other.
	var from_a := a.speed * (cos(a.heading) * n.x + sin(a.heading) * n.y)
	var from_b := -b.speed * (cos(b.heading) * n.x + sin(b.heading) * n.y)
	if from_a + from_b <= Rules.BUMP_MIN_CLOSING_TILES_PER_S:
		return events
	_kicks.hit(a, b, n, from_a, from_b)
	var lie := _lie(a, b)
	var way := lie.right * _side(a, b, lie) * Rules.BUMP_APART_TILES / 2.0
	var hop := Hop.new()
	hop.a_id = a.id
	hop.b_id = b.id
	hop.way_a = RallyVec.new(-way.x, -way.y)
	hop.way_b = RallyVec.new(way.x, way.y)
	_hops["%s|%s" % [a.id, b.id]] = hop
	if from_a >= from_b - Rules.BUMP_BOTH_WITHIN_TILES_PER_S:
		events.append(_event(a, b))
	if from_b >= from_a - Rules.BUMP_BOTH_WITHIN_TILES_PER_S:
		events.append(_event(b, a))
	return events


func _event(bumper: RallyCar, bumped: RallyCar) -> RallySimEvent:
	var event := RallySimEvent.new(bumper.id, RallyCar.Event.BUMP)
	event.other_id = bumped.id
	return event


func _lie(a: RallyCar, b: RallyCar) -> Lie:
	var lie := Lie.new()
	var both := Vector2.from_angle(a.heading) + Vector2.from_angle(b.heading)
	lie.along = both.normalized() if both.length() > 0.1 else Vector2.from_angle(a.heading)
	lie.right = Vector2(-lie.along.y, lie.along.x)
	var d := Vector2(b.x - a.x, b.y - a.y)
	lie.aside = d.dot(lie.right)
	lie.ahead = d.dot(lie.along)
	return lie


# 1 when the second car parts to the right of the first, -1 to the left. In line with each other, the one behind takes
# the side on which the road has more room beside the one ahead.
func _side(a: RallyCar, b: RallyCar, lie: Lie) -> float:
	# Beside each other, each stays on its own side; only one behind the other may change over.
	var beside := absf(lie.ahead) < Rules.CONTACT_IN_LINE_TILES and lie.aside != 0.0
	if beside or absf(lie.aside) >= Rules.CONTACT_IN_LINE_TILES:
		return signf(lie.aside)
	var b_leads := lie.ahead >= 0.0
	var front := b if b_leads else a
	var front_right := signf(_track.lateral_offset(front.x, front.y))
	if front_right == 0.0:
		return 1.0
	# The one behind goes the other way from the side the front car is on.
	return front_right if b_leads else -front_right


# Parts an overlapping pair: sideways, and for one behind the other also the front car on a little.
func _part(dt: float, a: RallyCar, b: RallyCar, touch: RallyContact.Touch) -> void:
	var radius := Rules.CAR_CONTACT_HALF_WIDE_TILES * _settings.car_size
	var spine := 2.0 * (Rules.CAR_CONTACT_HALF_LONG_TILES * _settings.car_size - radius)
	var lie := _lie(a, b)
	# How far the ends are past each other: 0 for cars side by side.
	var past := maxf(0.0, absf(lie.ahead) - spine)
	var need := sqrt(maxf(0.0, 4.0 * radius * radius - past * past))
	# Cars turned toward each other can be in each other from the side however far ahead one is: the way apart says.
	var across := absf(touch.away.dot(lie.right))
	var lack := maxf(need - absf(lie.aside), touch.depth / maxf(across, 0.5))
	var sideways := past == 0.0 or across > Rules.CONTACT_SIDEWAYS_SHARE
	var apart := lack if sideways else minf(lack, Rules.SLIDE_PAST_TILES_PER_S * dt)
	_share(a, b, lie.right * _side(a, b, lie) * apart)
	# A kick is all the way on that a car gets from a bump.
	if past == 0.0 or _kicks.throws(b.id if lie.ahead >= 0.0 else a.id):
		return
	var key := "%s|%s" % [a.id, b.id]
	var done: float = _nudged.get(key, 0.0)
	var front := b if lie.ahead >= 0.0 else a
	# What this step has no room for comes in the next one: only what is asked for counts as done.
	var on := minf(minf(touch.depth * Rules.CONTACT_SEPARATION_SHARE, Rules.BUMP_MAX_GAIN_TILES - done), _left_of(front))
	if on <= 0.0:
		return
	_nudged[key] = done + on
	_move(front, lie.along * on)


# Takes the two `apart` tiles from each other, half each; what one may not go, the other goes.
func _share(a: RallyCar, b: RallyCar, apart: Vector2) -> void:
	var rest := apart + _move(a, -apart / 2.0)
	var short := rest - _move(b, rest)
	if short.length() > LEFT_OVER_TILES and not _is_done(a):
		_move(a, -short)


# How much farther this step's contact may move the car: all it may in a step until something has moved it.
func _left_of(car: RallyCar) -> float:
	var most := maxf(Rules.CONTACT_MOST_PER_STEP_TILES, Rules.CONTACT_MOST_OF_DRIVE * car.cruise * _step_s)
	return _left.get(car.id, most)


# True when more parting in this step would not move the car.
func _is_done(car: RallyCar) -> bool:
	return _stopped.has(car.id) or _left_of(car) <= LEFT_OVER_TILES


# Moves a car by `by` as far as it may go, and returns how far it went: nobody is moved on once the step's contact has
# moved it its most, and what _forward and _go hold back holds here.
func _move(car: RallyCar, by: Vector2) -> Vector2:
	var left := _left_of(car)
	if left <= LEFT_OVER_TILES:
		return Vector2.ZERO
	var wanted := _forward(car, by).limit_length(left)
	var reached := _go(car, wanted)
	if reached < 1.0:
		_stopped[car.id] = true
	var went := wanted * reached
	_left[car.id] = left - went.length()
	return went


# `by` with no part of it back along the car's way.
func _forward(car: RallyCar, by: Vector2) -> Vector2:
	var heading := Vector2.from_angle(car.heading)
	return by - heading * minf(0.0, by.dot(heading))


# Takes a car along `wanted` as far as the road lets a push: never past the road's edge or onto a ramp from its side.
# Returns the share of the way it went. `onto_gravel` lets it go as far out as its own driving may.
func _go(car: RallyCar, wanted: Vector2, onto_gravel := false) -> float:
	var dx := wanted.x
	var dy := wanted.y
	var reached := 1.0
	# The car's own distance, once: the halvings of a stopped move would search for it again and again.
	var out := _track.distance_to_centerline(car.x, car.y)
	var past := PushEdge.past_limit(_track, out, car.x, car.y)
	if onto_gravel and _track.edges != null:
		past = PushEdge.past_ground(_track, out, car.x, car.y)
		out = PushEdge.as_on_gravel(_track, out)
	if not _allowed(car, car.x + dx, car.y + dy, out, past):
		# Every spot the halving asks about lies on this move, so only its few segments need measuring.
		_track.narrow(car.x, car.y, car.x + dx, car.y + dy)
		var low := 0.0
		# A push out from past the wall margin, as of a car scraping the wall: every halving would be refused.
		if not _track.leaves(car.x, car.y, dx, dy, PushEdge.farthest(_track, out)):
			for i in HALVINGS:
				var middle := (low + reached) / 2.0
				if _allowed(car, car.x + dx * middle, car.y + dy * middle, out, past):
					low = middle
				else:
					reached = middle
		reached = low
		_track.widen()
	car.x += dx * reached
	car.y += dy * reached
	return reached


func _allowed(car: RallyCar, to_x: float, to_y: float, car_out: float, past: float) -> bool:
	if not PushEdge.allows(_track, car_out, past, to_x, to_y):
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
