## What the hosts say of the leader: a new one, one far ahead, and after a long quiet one who has somebody right
## behind.
extends RefCounted

const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Words := preload("res://scripts/party/screens/hosts_rally_words.gd")
const Said := preload("res://scripts/party/screens/hosts_rally_said.gd")
const View := preload("res://scripts/party/screens/hosts_rally_view.gd")

## A new leader counts once they have led this long, and not before this long after GO.
const LED_S := 0.8
const FIRST_NEWS_S := 5.0
## A new leader that found the talk busy is told again this long after they count as one.
const NEWS_WAITS_S := 3.0
## More than this ahead is "out in front".
const FAR_S := 2.0
const FAR_EVERY_S := 20.0
## After this long without a sentence, a leader who has had somebody right behind for LULL_CLOSE_S is worth a word.
const LULL_S := 12.0
const LULL_CLOSE_S := 1.0

## The leader of this picture.
var leader := ""

var _view: View
var _said: Said
var _since_s := 0.0
## The one last counted as leader.
var _known := ""
var _far := false
var _far_said_s := Said.NEVER
var _close_since_s := Said.NEVER
## The news of the latest new leader, kept to be told again.
var _news: Moment
var _news_of := ""


func _init(view: View, said: Said) -> void:
	_view = view
	_said = said


## The race is left: what is kept to be told again holds this object, and with it the race.
func drop() -> void:
	_news = null


## Somebody else has told that this car leads now.
func heard_of(id: String) -> void:
	_known = id


## One picture; `lane`: nothing lesser is told just now.
func follow(lane: bool) -> void:
	var first := _view.order[0]
	if _known == "":
		_known = first
	if first != leader:
		leader = first
		_since_s = _view.now()
		_far = false
	_follow_lull(lane)
	_follow_news(lane)


func _follow_news(lane: bool) -> void:
	var led_s := _view.now() - _since_s
	if led_s < LED_S or _view.car(leader).finished:
		return
	var early := _view.now() < FIRST_NEWS_S
	var far := _view.second_gap_s() > FAR_S
	if leader != _known:
		# Far ahead they are "out in front" instead, and old news is no news.
		if early or lane or far or led_s > LED_S + NEWS_WAITS_S:
			_known = leader
		elif not _said.held_off(_view.now()):
			_tell_new()
	if not far:
		_far = false
	elif not _far and not early:
		_far = true
		if not lane and _view.now() - _far_said_s >= FAR_EVERY_S:
			_said.tell(_front(leader), _view.now())


# Told in every picture until it is said, so that it starts as soon as the talk is free.
func _tell_new() -> void:
	if _news_of != leader:
		_news_of = leader
		_news = _new_leader(leader)
	_said.again(_news, _view.now())


func _new_leader(id: String) -> Moment:
	var moment := Moment.new(_view.line(Words.TAKES_LEAD, id), Moment.Rank.NEWS)
	moment.still = func() -> bool: return _view.order[0] == id
	moment.said = func() -> void: _known = id
	# Whoever is second when the answer is due: by then it may be another car than when the leader was new.
	moment.reply = func() -> Moment.Line:
		_view.rank()
		return _view.look_out(id, _view.order[1], _said)
	return moment


func _front(id: String) -> Moment:
	var moment := Moment.new(_view.line(Words.OUT_IN_FRONT, id), Moment.Rank.NEWS)
	moment.still = func() -> bool: return _view.order[0] == id
	moment.said = func() -> void: _far_said_s = _view.now()
	return moment


# A long quiet: somebody right behind the leader, or the leader still far ahead.
func _follow_lull(lane: bool) -> void:
	var now := _view.now()
	if not _view.close_behind():
		_close_since_s = Said.NEVER
	elif _close_since_s == Said.NEVER:
		_close_since_s = now
	if lane or now < FIRST_NEWS_S or now - _said.last_s < LULL_S or _said.held_off(now) \
			or _view.car(leader).finished:
		return
	if _close_since_s != Said.NEVER and now - _close_since_s >= LULL_CLOSE_S:
		var second := _view.order[1]
		var id := leader
		var moment := Moment.new(_view.line(Words.OUT_IN_FRONT, id), Moment.Rank.NEWS)
		moment.still = func() -> bool: return _view.order[0] == id
		moment.reply = func() -> Moment.Line: return _view.look_out(id, second, _said)
		_said.tell(moment, now)
	elif _view.second_gap_s() > FAR_S and now - _far_said_s >= FAR_EVERY_S:
		_said.tell(_front(leader), now)
