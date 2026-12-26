## What the carrying toy shows from one picture to the next: its face, how its body squashes and leans, its hops,
## sweat, puffs and stars. All of it is only looks; the piece follows the hand as the rules say. It knows no nodes.
extends RefCounted

const Hand := preload("res://scripts/shape/shape_hand.gd")
const Faces := preload("res://scripts/shape/worker_faces.gd")
const Face := Faces.Face

## What the arms do: hold the piece or reach for the pointer, go up in joy, clap, or fly to the cheeks in surprise.
enum Arms { HOLD, RAISED, CLAP, CHEEKS }

## The tug that fails when a heavy piece is picked up.
const TUG_S := 0.3
const HEAVE_S := 0.3
const GLAD_S := 0.5
const OOPS_S := 0.6
const PUFF_S := 0.5
const LIFT_S := 0.12
## A blink every so often, this long.
const BLINK_EVERY_S := 2.4
const BLINK_S := 0.12
## The hand is on its way from this speed, in field units a second.
const WALK_FROM := 3.0
## By weight, light first: the body, how far it leans into the piece (radians), the way of one step, the piece's size
## while held and how far its shadow moves aside. A heavy piece is lifted least.
const SQUASH: Array[Vector2] = [Vector2.ONE, Vector2(1.06, 0.94), Vector2(1.13, 0.87)]
const LEAN: Array[float] = [0.0, 0.1, 0.13]
const STRIDE: Array[float] = [2.6, 2.6, 1.6]
const HELD_SIZE := 1.08
const SHADOW: Array[Vector2] = [Vector2(2.2, 2.8), Vector2(1.9, 2.4), Vector2(1.3, 1.7)]
## A heavy piece makes it tremble, this far, this often a second.
const SHAKE := 0.28
const SHAKES_PER_S := 9.0
const GLAD_HOP := 4.0
const CHEER_HOP := 3.5
const CLAPS_PER_S := 3.0

var face := Face.CALM
var squash := Vector2.ONE
## Positive: into the piece.
var lean := 0.0
## How high over its feet's place, on the screen.
var hop := 0.0
var shake := 0.0
var sweat := false
## Steps walked so far; a whole number is one foot down.
var stride := 0.0
var walking := false
## 0 to 1 while the puff or the stars show, 2 when they do not.
var puff := 2.0
var puff_at := Vector2.ZERO
var spark := 2.0
var arms := Arms.HOLD
## Between the clapping gloves' middles.
var clap_gap := 0.0
var piece_scale := 1.0
var shadow_offset := Vector2.ZERO
## Seconds since it was made or started again.
var time := 0.0
## Where in its blink it starts, so that four toys do not blink as one.
var blink_from := 0.0

var _held_s := -1.0
var _weight := Hand.Weight.LIGHT
var _piece_at := Vector2.ZERO
var _seen := -1
var _glad_s := 0.0
var _oops_s := 0.0
var _puff_s := -1.0
var _ending := Arms.HOLD


## A new round: nothing held, nothing seen.
func start() -> void:
	_held_s = -1.0
	_seen = -1
	_glad_s = 0.0
	_oops_s = 0.0
	_puff_s = -1.0
	_ending = Arms.HOLD


func cheer() -> void:
	_ending = Arms.RAISED


func clap() -> void:
	_ending = Arms.CLAP


## Still, as while the player is away.
func rest() -> void:
	_calm()
	_held_s = -1.0
	_puff_s = -1.0
	puff = 2.0
	_glad_s = 0.0
	_oops_s = 0.0


## held is the held piece's outline, empty for an empty hand; moved is how far the toy went since the last step.
func step(hand: Hand, held: PackedVector2Array, moved: float, delta_s: float) -> void:
	time += delta_s
	_calm()
	walking = delta_s > 0.0 and moved / delta_s > WALK_FROM
	_hear(hand)
	_count(hand, held, delta_s)
	var holding := not held.is_empty()
	stride += moved / STRIDE[_weight if holding else Hand.Weight.LIGHT]
	if _ending != Arms.HOLD:
		_end()
	elif holding:
		_carry(hand.turning)
	else:
		_free(delta_s)


func _calm() -> void:
	face = Face.CALM
	squash = Vector2.ONE
	lean = 0.0
	hop = 0.0
	shake = 0.0
	sweat = false
	walking = false
	spark = 2.0
	arms = Arms.HOLD
	piece_scale = 1.0
	shadow_offset = Vector2.ZERO


## The first look at a hand takes what happened before it for old.
func _hear(hand: Hand) -> void:
	if _seen >= 0 and hand.happenings != _seen:
		_glad_s = GLAD_S if hand.last == Hand.Happening.PLACED else 0.0
		_oops_s = OOPS_S if hand.last == Hand.Happening.WRONG else 0.0
	_seen = hand.happenings


func _count(hand: Hand, held: PackedVector2Array, delta_s: float) -> void:
	if held.is_empty():
		if _held_s >= 0.0 and _weight == Hand.Weight.HEAVY:
			_puff_s = 0.0
			puff_at = _piece_at
		_held_s = -1.0
	else:
		_held_s = 0.0 if _held_s < 0.0 else _held_s + delta_s
		_weight = hand.weight
		_piece_at = _middle(held)
		_glad_s = 0.0
		_oops_s = 0.0
	puff = 2.0
	if _puff_s >= 0.0:
		_puff_s += delta_s
		puff = _puff_s / PUFF_S


func _carry(turning: bool) -> void:
	var heavy := _weight == Hand.Weight.HEAVY
	if heavy and _held_s < TUG_S:
		_tug(_held_s / TUG_S)
		return
	face = [Face.CALM, Face.FOCUSED, Face.STRAINING][_weight]
	squash = SQUASH[_weight]
	lean = LEAN[_weight]
	var up := clampf((_held_s - (TUG_S if heavy else 0.0)) / LIFT_S, 0.0, 1.0)
	piece_scale = lerpf(1.0, HELD_SIZE, up)
	shadow_offset = SHADOW[_weight] * up
	if heavy:
		shake = SHAKE * sin(time * TAU * SHAKES_PER_S)
		sweat = true
	elif _held_s < HEAVE_S:
		# Down and up again as it takes the piece.
		var bend := sin(_held_s / HEAVE_S * TAU)
		squash *= Vector2(1.0 + 0.1 * bend, 1.0 - 0.14 * bend)
	if turning:
		face = Face.TURNING


## Pulls, stretches and gets nowhere.
func _tug(u: float) -> void:
	var pull := sin(u * PI)
	face = Face.FOCUSED if u < 0.5 else Face.STRAINING
	squash = Vector2(1.0 - 0.1 * pull, 1.0 + 0.15 * pull)
	lean = -0.25 * pull


func _free(delta_s: float) -> void:
	if _glad_s > 0.0:
		var u := 1.0 - _glad_s / GLAD_S
		face = Face.DELIGHTED
		arms = Arms.RAISED
		hop = sin(u * PI) * GLAD_HOP
		spark = u
		_glad_s -= delta_s
	elif _oops_s > 0.0:
		face = Face.OOPS
		arms = Arms.CHEEKS
		squash = Vector2(1.04, 0.96)
		_oops_s -= delta_s
	else:
		var breath := 0.022 * sin(time * 2.6)
		squash = Vector2(1.0 - breath, 1.0 + breath)
		if walking:
			face = Face.CURIOUS
		if fposmod(time + blink_from, BLINK_EVERY_S) < BLINK_S:
			face = Face.BLINK


func _end() -> void:
	arms = _ending
	if _ending == Arms.RAISED:
		face = Face.CHEERING
		hop = absf(sin(time * PI * 2.0)) * CHEER_HOP
		spark = fposmod(time * 1.4, 1.0)
	else:
		clap_gap = 1.1 + 1.6 * absf(sin(time * PI * CLAPS_PER_S))
		squash = Vector2(1.0, 1.0 + 0.04 * sin(time * PI * CLAPS_PER_S * 2.0))


static func _middle(outline: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for point in outline:
		sum += point
	return sum / outline.size()
