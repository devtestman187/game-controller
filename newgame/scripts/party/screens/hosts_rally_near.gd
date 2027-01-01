## What the hosts say of cars that are close: two side by side, and the last one coming up through the field. Made for
## one race, so that nothing of it is left for the next.
extends RefCounted

const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const Words := preload("res://scripts/party/screens/hosts_rally_words.gd")
const Said := preload("res://scripts/party/screens/hosts_rally_said.gd")
const View := preload("res://scripts/party/screens/hosts_rally_view.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const BESIDE_S := 0.15
const BESIDE_FOR_S := 1.0
const BESIDE_EVERY_S := 20.0
## While somebody is right behind the leader a change is near: its news needs the quiet that this line would take.
const BESIDE_NEAR_EVERY_S := 40.0
## Behind: the last car gained this many places within this long, in a race of at least this many cars.
const GAINED := 2
const GAINED_IN_S := 6.0
const GAINED_CARS := 3

var _view: View
var _said: Said
var _beside_said_s := Said.NEVER
## By the car behind: since when it is beside the one ahead, and its "side by side", kept to be told again.
var _beside_since: Dictionary[String, float] = {}
var _beside_news: Dictionary[String, Moment] = {}
## By car: when it was last the last one.
var _last_at: Dictionary[String, float] = {}


func _init(view: View, said: Said) -> void:
	_view = view
	_said = said


## The race is left: what is kept to be told again holds this object, and with it the race.
func drop() -> void:
	_beside_news.clear()


## One picture; `lane`: nothing lesser is told just now.
func follow(lane: bool) -> void:
	_follow_beside(lane)
	_follow_behind(lane)


func _follow_beside(lane: bool) -> void:
	var gap_s := _view.second_gap_s()
	var every := BESIDE_NEAR_EVERY_S if gap_s >= 0.0 and gap_s <= View.CLOSE_MOST_S else BESIDE_EVERY_S
	var now := _view.now()
	var track := _view.session.sim.track
	var ahead: RallyCar = null
	var ahead_at := 0.0
	for i in _view.order.size():
		var behind := _view.order[i]
		# Each car is measured once, for the pair it ends and the pair it begins.
		var car := _view.car(behind)
		var at := car.race_distance(track)
		var beside := ahead != null and _is_beside(ahead, car, ahead_at - at)
		ahead = car
		ahead_at = at
		if not beside:
			_beside_since.erase(behind)
			continue
		var since: float = _beside_since.get_or_add(behind, now)
		if lane or now - since < BESIDE_FOR_S or now - _beside_said_s < every or _said.held_off(now) \
				or not _said.room_for_small(now):
			continue
		if not _beside_news.has(behind):
			_beside_news[behind] = _beside_moment(behind)
		_said.again(_beside_news[behind], now)


func _beside_moment(behind: String) -> Moment:
	var moment := Moment.new(Line.new(Words.BESIDE))
	moment.still = func() -> bool: return _view.order.find(behind) > 0 and _beside(_view.order.find(behind))
	moment.said = func() -> void: _beside_said_s = _view.now()
	return moment


# Whether the car in that place (from 0) is beside the one ahead of it.
func _beside(place: int) -> bool:
	var ahead := _view.order[place - 1]
	var behind := _view.order[place]
	return _is_beside(_view.car(ahead), _view.car(behind), _view.distance(ahead) - _view.distance(behind))


static func _is_beside(ahead: RallyCar, behind: RallyCar, apart_tiles: float) -> bool:
	if behind.finished or ahead.finished:
		return false
	return absf(apart_tiles) / maxf(behind.speed, View.LEAST_SPEED) <= BESIDE_S


func _follow_behind(lane: bool) -> void:
	var cars := _view.order.size()
	if cars < GAINED_CARS:
		return
	for i in cars:
		var id := _view.order[i]
		if i == cars - 1:
			_last_at[id] = _view.now()
		elif i <= cars - 1 - GAINED and _view.now() - _last_at.get(id, Said.NEVER) <= GAINED_IN_S:
			_last_at.erase(id)
			if not lane and not _view.car(id).finished and _said.room_for_small(_view.now()):
				var moment := Moment.new(_view.line(Words.FROM_BEHIND, id))
				moment.still = func() -> bool: return _view.order.find(id) <= cars - 1 - GAINED
				_said.tell(moment, _view.now())
