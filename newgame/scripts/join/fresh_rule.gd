## When a press counts on a page, one rule for the party's pages (party/screens/fresh_guard.gd), the party's own reward
## and the list of found games (find_view.gd). It lives here as the lowest of those who use it. A page that has just come up, or was just uncovered, takes no press for a moment, and a press also has to
## come after a pause from the last one that was swallowed: so neither a child's second press nor steady tapping runs
## on through the pages. Call see() with the page in front, step() with the time that passes, and press() for each press.
extends RefCounted

## A page's wait: long enough for a second press meant for the page before.
const FRESH_S := 0.5
## The least time after a swallowed press; a child who keeps tapping never gets past it.
const QUIET_S := 0.3
## The end page's and the reward's wait: what was won is always seen.
const END_FRESH_S := 1.5
## Sums of picture times are not exact.
const SLACK_S := 0.001

## The page in front, by instance id; 0 where nothing is guarded.
var _front_id := 0
var _wait_s := 0.0
## By who pressed: the time since their last swallowed press. One who keeps tapping holds up nobody else.
var _since_swallowed_s: Dictionary[int, float] = {}


## `front` is the page a press would land on, or null where every press counts (a running game, the steering page).
## One that was not in front before starts its wait.
func see(front: Object, wait_s: float = FRESH_S) -> void:
	var id := 0 if front == null else front.get_instance_id()
	if id == _front_id:
		return
	_front_id = id
	_wait_s = wait_s


## What lies under a finger has changed on the page in front: its wait starts again.
func renew(wait_s: float = FRESH_S) -> void:
	_wait_s = wait_s


func step(delta_s: float) -> void:
	_wait_s -= delta_s
	for who in _since_swallowed_s:
		_since_swallowed_s[who] += delta_s


## Asks about one press: true when it is to do nothing. `who` tells apart those who press; a page of one device has one.
func press(who: int = 0) -> bool:
	var since_s: float = _since_swallowed_s.get(who, QUIET_S)
	if _front_id == 0 or (_wait_s <= SLACK_S and since_s >= QUIET_S - SLACK_S):
		return false
	_since_swallowed_s[who] = 0.0
	return true
