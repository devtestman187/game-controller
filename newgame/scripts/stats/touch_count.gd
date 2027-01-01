extends RefCounted
## The phone's touch counts for one game, ported from the old app's segment counters (packages/metrics segment.dart):
## touches, presses and hold times per button, taps on nothing on a coarse grid, near misses, slide-offs, rapid taps,
## seconds the stick is used and at its edge, and seconds playing. Rules only: it never touches a node, the clock or
## a file. Times are in seconds from the game's own clock; positions and rectangles share one unit, and
## units_per_mm says how many of those units make a millimetre, so the old app's limits (in mm) hold on any scale.
##
## result() keys (short, so that a message stays small):
##   t   touches
##   pr  presses per button
##   hs  total hold seconds per button, two decimals
##   hm  longest hold seconds per button, two decimals
##   em  taps on nothing, per grid cell "column,row"
##   nm  near misses per button
##   so  slide-offs per button (a finger that started on the button and left it for nothing)
##   rp  rapid taps per button, and "empty" for taps on nothing
##   ss  seconds the stick was used
##   se  seconds the stick was at its edge
##   ps  seconds playing, from begin to finish
## The maps (pr, hs, hm, em, nm, so, rp) hold only the keys that are not zero.

const Limits := preload("res://scripts/stats/touch_limits.gd")

const MAX_BUTTONS := 12 ## The phone's buttons (8 today) with room to spare.
const EMPTY_SLOT := MAX_BUTTONS ## The slot after the buttons: taps on nothing in the rapid count.
const EMPTY_NAME := "empty"
const MAX_TOUCHES := 10 ## Fingers at once; a finger id outside 0 to 9 is ignored.
const RECENT_TAPS := 16 ## Taps kept for the rapid count: the newest ones within the window. Fixed, so nothing grows.
const NO_BUTTON := -1
const GRID_COLUMNS := Limits.GRID_COLUMNS
const GRID_ROWS := Limits.GRID_ROWS
const NEAR_MISS_MM := 8.0 ## Old app: an empty tap this close to a control is a near miss.
const RAPID_COUNT := 4 ## Old app: this many taps on one spot within the window are one rapid tap.
const RAPID_WINDOW_S := 1.0
const RAPID_RADIUS_MM := 6.0 ## Old app: "one spot" is within this distance of the newest tap.
const STICK_EDGE := 0.95 ## Old app: a stick this far out is at full deflection.
const MOST_COUNT := Limits.MOST_COUNT
const MOST_SECONDS := Limits.MOST_SECONDS

var _area_w: float
var _area_h: float
var _units_per_mm: float
var _begun := false
var _open := false
var _begin_s := 0.0
var _play_s := 0.0
var _touches := 0
var _names: PackedStringArray = []
var _index: Dictionary[String, int] = {}
## Per button: left, top, right, bottom in the shared unit.
var _rects := PackedFloat64Array()
var _presses := PackedInt32Array()
var _near := PackedInt32Array()
var _slide := PackedInt32Array()
var _rapid := PackedInt32Array()
var _held := PackedByteArray()
var _held_since := PackedFloat64Array()
var _hold_s := PackedFloat64Array()
var _hold_max_s := PackedFloat64Array()
var _cells := PackedInt32Array()
var _touch_down := PackedByteArray()
var _touch_on := PackedInt32Array()
var _tap_at := PackedFloat64Array()
var _tap_x := PackedFloat64Array()
var _tap_y := PackedFloat64Array()
var _tap_n := 0
var _stick_used_s := 0.0
var _stick_edge_s := 0.0


func _init(area_w: float, area_h: float, units_per_mm: float) -> void:
	_area_w = area_w
	_area_h = area_h
	_units_per_mm = units_per_mm
	_rects.resize(MAX_BUTTONS * 4)
	_presses.resize(EMPTY_SLOT + 1)
	_near.resize(EMPTY_SLOT + 1)
	_slide.resize(EMPTY_SLOT + 1)
	_rapid.resize(EMPTY_SLOT + 1)
	_held.resize(MAX_BUTTONS)
	_held_since.resize(MAX_BUTTONS)
	_hold_s.resize(MAX_BUTTONS)
	_hold_max_s.resize(MAX_BUTTONS)
	_cells.resize(GRID_COLUMNS * GRID_ROWS)
	_touch_down.resize(MAX_TOUCHES)
	_touch_on.resize(MAX_TOUCHES)
	_tap_at.resize(RECENT_TAPS)
	_tap_x.resize(RECENT_TAPS)
	_tap_y.resize(RECENT_TAPS)
	_presses.fill(0)
	_near.fill(0)
	_slide.fill(0)
	_rapid.fill(0)
	_held.fill(0)
	_hold_s.fill(0.0)
	_hold_max_s.fill(0.0)
	_cells.fill(0)
	_touch_down.fill(0)
	_touch_on.fill(NO_BUTTON)


## A button with its rectangle; set up before begin(). A name twice, or more than MAX_BUTTONS, changes nothing.
func add_button(button: String, left: float, top: float, width: float, height: float) -> void:
	if _begun or _index.has(button) or _names.size() >= MAX_BUTTONS:
		return
	if not (is_finite(left) and is_finite(top) and width >= 0.0 and height >= 0.0):
		return
	var i := _names.size()
	_names.append(button)
	_index[button] = i
	_rects[i * 4] = left
	_rects[i * 4 + 1] = top
	_rects[i * 4 + 2] = left + width
	_rects[i * 4 + 3] = top + height


## The game starts: counting starts, and only once.
func begin(at_s: float) -> void:
	if _begun or not _ok_time(at_s):
		return
	_begun = true
	_open = true
	_begin_s = at_s


## The game ends: holds still down are closed here, and later calls change nothing.
func finish(at_s: float) -> void:
	if not _open or not _ok_time(at_s):
		return
	for i in _names.size():
		if _held[i] == 1:
			_close_hold(i, at_s)
	_play_s = maxf(0.0, at_s - _begin_s)
	_open = false


func touch_down(touch_id: int, x: float, y: float, at_s: float) -> void:
	if not _can_touch(touch_id, x, y, at_s):
		return
	_touches += 1
	_touch_down[touch_id] = 1
	var hit := _button_at(x, y)
	_touch_on[touch_id] = hit
	if hit == NO_BUTTON:
		_count_cell(x, y)
		_count_near_miss(x, y)
	_keep_recent_taps(at_s)
	_add_tap(x, y, at_s)
	if _taps_on_spot(x, y) == RAPID_COUNT:
		_rapid[hit if hit != NO_BUTTON else EMPTY_SLOT] += 1


## A finger that started on a button and is now on nothing has slid off it. Moving from one button to another is no slide.
func touch_move(touch_id: int, x: float, y: float) -> void:
	if not _open or not _touch_id_ok(touch_id) or _touch_down[touch_id] == 0 or not _ok_point(x, y):
		return
	var now := _button_at(x, y)
	var was := _touch_on[touch_id]
	if was != NO_BUTTON and now == NO_BUTTON:
		_slide[was] += 1
	_touch_on[touch_id] = now


func touch_up(touch_id: int) -> void:
	if not _touch_id_ok(touch_id):
		return
	_touch_down[touch_id] = 0
	_touch_on[touch_id] = NO_BUTTON


func press(button: String, at_s: float) -> void:
	var i := _button_index(button)
	if not _open or i == NO_BUTTON or _held[i] == 1 or not _ok_time(at_s):
		return
	_presses[i] += 1
	_held[i] = 1
	_held_since[i] = at_s


func release(button: String, at_s: float) -> void:
	var i := _button_index(button)
	if not _open or i == NO_BUTTON or _held[i] == 0 or not _ok_time(at_s):
		return
	_close_hold(i, at_s)


## The stick was used over a step of dt_s seconds (a thumb on it).
func stick_used(dt_s: float) -> void:
	if _open and _ok_time(dt_s):
		_stick_used_s += dt_s


## The stick was at deflection (0 to 1) over a step of dt_s seconds; the step counts as edge time from STICK_EDGE.
func stick_deflection(dt_s: float, deflection: float) -> void:
	if _open and _ok_time(dt_s) and is_finite(deflection) and deflection >= STICK_EDGE:
		_stick_edge_s += dt_s


func result() -> Dictionary[String, Variant]:
	var out: Dictionary[String, Variant] = {
		"t": mini(_touches, MOST_COUNT),
		"pr": _counts(_presses),
		"hs": _seconds_map(_hold_s),
		"hm": _seconds_map(_hold_max_s),
		"em": _cells_map(),
		"nm": _counts(_near),
		"so": _counts(_slide),
		"rp": _counts(_rapid),
		"ss": _seconds(_stick_used_s),
		"se": _seconds(_stick_edge_s),
		"ps": _seconds(_play_s),
	}
	return out


func _can_touch(touch_id: int, x: float, y: float, at_s: float) -> bool:
	return _open and _touch_id_ok(touch_id) and _ok_point(x, y) and _ok_time(at_s)


func _touch_id_ok(touch_id: int) -> bool:
	return touch_id >= 0 and touch_id < MAX_TOUCHES


func _ok_point(x: float, y: float) -> bool:
	return is_finite(x) and is_finite(y)


func _ok_time(at_s: float) -> bool:
	return is_finite(at_s) and at_s >= 0.0


func _button_index(button: String) -> int:
	if _index.has(button):
		return _index[button]
	return NO_BUTTON


## The button drawn on top under the point (the one added last), or NO_BUTTON.
func _button_at(x: float, y: float) -> int:
	for i in range(_names.size() - 1, -1, -1):
		if _distance(i, x, y) == 0.0:
			return i
	return NO_BUTTON


func _nearest_button(x: float, y: float) -> int:
	var best := NO_BUTTON
	var best_d := INF
	for i in _names.size():
		var d := _distance(i, x, y)
		if d < best_d:
			best_d = d
			best = i
	return best


## How far the point is from the button's rectangle: 0 inside it.
func _distance(i: int, x: float, y: float) -> float:
	var dx := maxf(maxf(_rects[i * 4] - x, 0.0), x - _rects[i * 4 + 2])
	var dy := maxf(maxf(_rects[i * 4 + 1] - y, 0.0), y - _rects[i * 4 + 3])
	return sqrt(dx * dx + dy * dy)


func _count_near_miss(x: float, y: float) -> void:
	var near := _nearest_button(x, y)
	if near != NO_BUTTON and _distance(near, x, y) <= NEAR_MISS_MM * _units_per_mm:
		_near[near] += 1


func _count_cell(x: float, y: float) -> void:
	var column := clampi(floori(x / _area_w * GRID_COLUMNS), 0, GRID_COLUMNS - 1)
	var row := clampi(floori(y / _area_h * GRID_ROWS), 0, GRID_ROWS - 1)
	_cells[row * GRID_COLUMNS + column] += 1


func _close_hold(i: int, at_s: float) -> void:
	var dur := maxf(0.0, at_s - _held_since[i])
	_held[i] = 0
	_hold_s[i] += dur
	_hold_max_s[i] = maxf(_hold_max_s[i], dur)


## Drops the taps older than the rapid window, keeping the order of the rest.
func _keep_recent_taps(at_s: float) -> void:
	var kept := 0
	for i in _tap_n:
		if at_s - _tap_at[i] <= RAPID_WINDOW_S:
			_copy_tap(kept, i)
			kept += 1
	_tap_n = kept


## When the ring is full the oldest tap goes, so a burst of more than RECENT_TAPS taps in one window is cut short.
func _add_tap(x: float, y: float, at_s: float) -> void:
	if _tap_n == RECENT_TAPS:
		for i in range(1, RECENT_TAPS):
			_copy_tap(i - 1, i)
		_tap_n -= 1
	_tap_at[_tap_n] = at_s
	_tap_x[_tap_n] = x
	_tap_y[_tap_n] = y
	_tap_n += 1


func _copy_tap(to: int, from: int) -> void:
	_tap_at[to] = _tap_at[from]
	_tap_x[to] = _tap_x[from]
	_tap_y[to] = _tap_y[from]


## The taps kept, the newest included, within the radius of the point.
func _taps_on_spot(x: float, y: float) -> int:
	var radius := RAPID_RADIUS_MM * _units_per_mm
	var n := 0
	for i in _tap_n:
		var dx := _tap_x[i] - x
		var dy := _tap_y[i] - y
		if dx * dx + dy * dy <= radius * radius:
			n += 1
	return n


func _counts(values: PackedInt32Array) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for i in values.size():
		if values[i] > 0:
			out[_name_of(i)] = mini(values[i], MOST_COUNT)
	return out


func _seconds_map(values: PackedFloat64Array) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	for i in values.size():
		if values[i] > 0.0:
			out[_name_of(i)] = _seconds(values[i])
	return out


func _cells_map() -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for i in _cells.size():
		if _cells[i] > 0:
			var column := i % GRID_COLUMNS
			var row := floori(float(i) / GRID_COLUMNS)
			out["%d,%d" % [column, row]] = mini(_cells[i], MOST_COUNT)
	return out


func _name_of(i: int) -> String:
	if i < _names.size():
		return _names[i]
	return EMPTY_NAME


## Two decimals, and never above MOST_SECONDS.
func _seconds(s: float) -> float:
	return roundf(minf(s, MOST_SECONDS) * 100.0) / 100.0
