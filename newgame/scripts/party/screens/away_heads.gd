## The players who are away, on the big screen: a sign for each (away_sign.gd). A page says where they stand, as a
## block that flows in a region or as one row beside a race's start, and hands over the party's players; it writes only
## what changed, and whoever is back is gone at once.
extends Control

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Sign := preload("res://scripts/party/screens/away_sign.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Limits := preload("res://scripts/limits.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## The most that are shown, the most that play in a party.
const MOST := Limits.PARTY_PLAYERS
## The text's size as a share of the safe height, over the TV's floor of 2.5% of the screen, and the least a phone
## held in one hand reads; how much larger it is where the page has room.
const TEXT_HIGH := 0.03
const TEXT_LEAST_PX := 14
const LARGE := 1.5
## The room from the safe area's edge, as a share of the safe height: at least 2.5% of the screen's height, also where
## a phone's safe area is lower than its screen. Many TVs cut the outermost edge off.
const MARGIN_HIGH := 0.027
## The room between two signs, as a share of the safe height.
const GAP_HIGH := 0.006
## In a race with this many away, only the newest keeps their sign.
const HEADS_FROM := 3
## How far apart bare heads stand, as shares of their side: their pictures have clear sides, and in little room they
## stand in front of each other a bit, as a group.
const STEP_MOST := 0.8
const STEP_LEAST := 0.5

## Changes made to what is on screen.
var writes := 0

var _signs: Array[Sign] = []
## Who is on each sign now; seat 0 for a sign that is not shown.
var _seats := PackedInt32Array()
var _names := PackedStringArray()
## The hat, animal and face on each sign; the head is gray, so the color does not show.
var _hats := PackedStringArray()
var _animals := PackedStringArray()
var _faces := PackedStringArray()
## The sign of who left last.
var _newest := 0
var _region := Rect2()
var _high := 0.0
var _large := false
var _middle := false
## A race's start grid, from its left to its right edge; the row keeps off it. Zero for a block.
var _grid := Vector2.ZERO


func _init() -> void:
	name = "Away"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seats.resize(MOST)
	_names.resize(MOST)
	_hats.resize(MOST)
	_animals.resize(MOST)
	_faces.resize(MOST)
	for i in MOST:
		var one := Sign.new()
		one.name = "Away%d" % i
		add_child(one)
		_signs.append(one)


static func margin(area: Rect2) -> float:
	return ceilf(area.size.y * MARGIN_HIGH)


## The region from the safe area's own corner, `wide` and `high`, without the margins inside it.
static func inside(area: Rect2, wide: float, high: float) -> Rect2:
	var gap := margin(area)
	return Rect2(area.position + Vector2(gap, gap), Vector2(wide - gap * 2.0, high - gap * 2.0))


## A block in `region`, from its top left corner or in its middle; safe_high is the safe height they are sized by.
func lay_out(region: Rect2, safe_high: float, large := false, middle := false) -> void:
	_lay(region, safe_high, large, middle, Vector2.ZERO)


## One row along the top of `region`, ending at its right, off the start grid between grid.x and grid.y.
func lay_row(region: Rect2, safe_high: float, grid: Vector2) -> void:
	_lay(region, safe_high, false, false, grid)


func show_players(players: Array[Player]) -> void:
	var at := 0
	var changed := false
	var newest := 0
	var newest_ms := 0
	for player in players:
		if not player.here and at < MOST:
			changed = _put(at, player.seat, player.name, player.look) or changed
			if at == 0 or player.away_ms <= newest_ms:
				newest = at
				newest_ms = player.away_ms
			at += 1
	while at < MOST:
		changed = _put(at, 0, "", null) or changed
		at += 1
	if changed or newest != _newest:
		_newest = newest
		_arrange()


func _lay(region: Rect2, safe_high: float, large: bool, middle: bool, grid: Vector2) -> void:
	if region == _region and safe_high == _high and large == _large and middle == _middle and grid == _grid:
		return
	_region = region
	_high = safe_high
	_large = large
	_middle = middle
	_grid = grid
	writes += 1
	_arrange()


## True when this sign had somebody else on it.
func _put(index: int, seat: int, called: String, look: PlayerLook) -> bool:
	var hat := "" if look == null else look.hat
	var animal := "" if look == null else look.animal
	var face := "" if look == null else look.face
	if _seats[index] == seat and _names[index] == called and _hats[index] == hat and _animals[index] == animal \
			and _faces[index] == face:
		return false
	_seats[index] = seat
	_names[index] = called
	_hats[index] = hat
	_animals[index] = animal
	_faces[index] = face
	_signs[index].set_player(called, look)
	writes += 1
	return true


func _arrange() -> void:
	if _high == 0.0:
		return
	var shown: Array[Sign] = []
	for i in MOST:
		if _seats[i] != 0:
			shown.append(_signs[i])
	if shown.is_empty():
		return
	if _grid == Vector2.ZERO:
		_arrange_block(shown)
	else:
		_arrange_row(shown)


func _base_px() -> int:
	return maxi(roundi(_high * TEXT_HIGH), TEXT_LEAST_PX)


func _look(shown: Array[Sign], px: int) -> void:
	var box := Parts.box(Style.CARD, Style.INK, Parts.edge_px(_high), _high)
	for one in shown:
		one.set_look(box, px)


## The largest text that fits, on one line before two, down to the small text.
func _arrange_block(shown: Array[Sign]) -> void:
	var px := roundi(_base_px() * LARGE) if _large else _base_px()
	var lines := 1
	while true:
		_look(shown, px)
		lines = 1
		if _fits(shown, lines):
			break
		lines = 2
		if _fits(shown, lines) or px <= _base_px():
			break
		px -= 1
	_flow(shown, lines)


func _fits(shown: Array[Sign], lines: int) -> bool:
	for one in shown:
		if one.size_with_sign(lines).x > _region.size.x:
			return false
	return _block_high(shown, _rows(shown, lines).size(), lines) <= _region.size.y


## All signs are as high as each other: their text is one size.
func _block_high(shown: Array[Sign], rows: int, lines: int) -> float:
	return (rows - 1) * shown[0].pitch(lines, roundf(_high * GAP_HIGH)) + shown[0].size_with_sign(lines).y


## The signs as they wrap in the region's width.
func _rows(shown: Array[Sign], lines: int) -> Array[Array]:
	var gap := roundf(_high * GAP_HIGH)
	var out: Array[Array] = []
	var taken := 0.0
	for one in shown:
		var wide := one.size_with_sign(lines).x
		if out.is_empty() or taken + gap + wide > _region.size.x:
			out.append([one])
			taken = wide
		else:
			var last: Array = out[out.size() - 1]
			last.append(one)
			taken += gap + wide
	return out


func _flow(shown: Array[Sign], lines: int) -> void:
	var gap := roundf(_high * GAP_HIGH)
	var rows := _rows(shown, lines)
	var y := _region.position.y
	if _middle:
		y = roundf(_region.get_center().y - _block_high(shown, rows.size(), lines) / 2.0)
	for row: Array in rows:
		var wide := -gap
		for one: Sign in row:
			wide += one.size_with_sign(lines).x + gap
		var x := roundf(_region.get_center().x - wide / 2.0) if _middle else _region.position.x
		for one: Sign in row:
			one.arrange(lines)
			one.position = Vector2(x, y)
			x += one.size.x + gap
		y += shown[0].pitch(lines, gap)


## One row: everybody's sign where few are away and they fit right of the start, else the newest sign at the right and
## bare heads for the rest, beside it or, without room there, left of the start.
func _arrange_row(shown: Array[Sign]) -> void:
	_look(shown, _base_px())
	var gap := roundf(_high * GAP_HIGH)
	var right := _region.end.x
	var room := right - _grid.y
	var full := -gap
	for one in shown:
		full += one.size_with_sign(1).x + gap
	var signs: Array[Sign] = shown.duplicate()
	var heads: Array[Sign] = []
	if shown.size() >= HEADS_FROM or (shown.size() > 1 and full > room):
		signs = [_signs[_newest]]
		heads = shown.filter(func(one: Sign) -> bool: return one != _signs[_newest])
	for i in range(signs.size() - 1, -1, -1):
		signs[i].arrange(1)
		signs[i].position = Vector2(right - signs[i].size.x, _region.position.y)
		right = signs[i].position.x - gap
	_place_heads(heads, right)


func _place_heads(heads: Array[Sign], right: float) -> void:
	if heads.is_empty():
		return
	for one in heads:
		one.arrange(0)
	var side := heads[0].size.x
	var step := roundf(side * STEP_MOST)
	var x := right - side - step * (heads.size() - 1)
	if x < _grid.y:
		x = _region.position.x
		if heads.size() > 1:
			step = clampf((_grid.x - x - side) / (heads.size() - 1), side * STEP_LEAST, side * STEP_MOST)
	for one in heads:
		one.position = Vector2(roundf(x), _region.position.y)
		x += step
