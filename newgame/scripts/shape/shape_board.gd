## The rules of one board and one player: moving, picking up, turning and dropping. Positions are field units. There
## is no clock here: a round (shape_round.gd) steps the board and decides when it ends.
extends RefCounted

const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Deal := preload("res://scripts/shape/shape_deal.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const ShapeEvent := preload("res://scripts/shape/shape_event.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Frames := preload("res://scripts/shape/shape_frames.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")

var puzzle: Puzzle
## What the sliders set, for this round.
var tuning: Tuning
## The part of the field this round is played in.
var frames: Frames
## Where each piece is, in the puzzle's order.
var lies: Array[Lie] = []
var pointer: Vector2
## The index of the piece in hand, or -1.
var held: int = -1

## From the held piece's middle to the pointer.
var _grab: Vector2 = Vector2.ZERO
var _grab_down: bool = false
## The layer the next piece put down gets: above every other.
var _next_layer: int = 0


## Without frames: the whole board and tray.
func _init(of_puzzle: Puzzle, rng: RandomNumberGenerator, of_frames: Frames = null,
		of_tuning: Tuning = null) -> void:
	tuning = Tuning.new() if of_tuning == null else of_tuning
	puzzle = of_puzzle
	frames = Frames.new() if of_frames == null else of_frames
	pointer = frames.start
	lies = Deal.deal(puzzle, rng, frames.tray_frame)
	_next_layer = lies.size()


## Where a piece's target is in the field.
func target_at(slot: int) -> Vector2:
	return Constants.BOARD.position + puzzle.pieces[slot].target


func placed_count() -> int:
	return lies.reduce(func(count: int, lie: Lie) -> int: return count + int(lie.state == Lie.State.LOCKED), 0)


func step(dt_s: float, controls: Controls) -> Array[ShapeEvent]:
	var dt := clampf(dt_s, 0.0, Constants.MAX_STEP_S)
	var pressed := controls.grab and not _grab_down
	_grab_down = controls.grab
	_move(controls.move.limit_length() * tuning.stick_speed_per_s * dt)
	if held >= 0:
		_turn(controls, dt)
	var events: Array[ShapeEvent] = []
	if pressed:
		if held >= 0:
			_drop(events)
		else:
			_pick_up(events)
	return events


## The nearest free target the piece fits, however far and however turned, or -1.
func nearest_free_slot(piece: int) -> int:
	var best := -1
	var best_distance := INF
	for slot in lies.size():
		if is_nan(_free_angle(piece, slot)):
			continue
		var distance := lies[piece].pos.distance_to(target_at(slot))
		if distance < best_distance:
			best = slot
			best_distance = distance
	return best


## The target the piece in hand would snap into if it were dropped now, or -1.
func drop_slot() -> int:
	return -1 if held < 0 else _matching_slot(held)


## Lets go of the piece in hand where it is, without judging the place.
func put_down() -> void:
	if held < 0:
		return
	lies[held].state = Lie.State.LOOSE
	_put_on_top(lies[held])
	held = -1


func _put_on_top(lie: Lie) -> void:
	lie.layer = _next_layer
	_next_layer += 1


func _move(push: Vector2) -> void:
	if held < 0:
		pointer = _pointer_in_field(pointer + push)
		return
	lies[held].pos = _inside_field(held, lies[held].pos + push)
	pointer = _pointer_in_field(lies[held].pos + _grab)


func _turn(controls: Controls, dt: float) -> void:
	var turn := controls.turn_buttons * Constants.ROTATION_SPEED_DEG_PER_S * dt
	var past := absf(controls.turn_stick) - Constants.STICK_DEAD_ZONE
	if past > 0:
		var push := minf(past / (1.0 - Constants.STICK_DEAD_ZONE), 1.0)
		var most := Constants.ROTATION_SPEED_DEG_PER_S * Constants.STICK_TURN_FACTOR * dt
		turn += signf(controls.turn_stick) * push * most
	if turn == 0:
		return
	var lie := lies[held]
	lie.angle_deg = fposmod(lie.angle_deg + turn, 360.0)
	# A turned outline can be wider than before.
	var inside := _inside_field(held, lie.pos)
	if inside != lie.pos:
		lie.pos = inside
		pointer = _pointer_in_field(inside + _grab)


func _pointer_in_field(at: Vector2) -> Vector2:
	var margin := Vector2.ONE * Constants.POINTER_RADIUS
	return at.clamp(frames.field.position + margin, frames.field.end - margin)


## The nearest place to "at" where the whole turned piece is inside the field; a piece bigger than the field is
## centered in it.
func _inside_field(piece: int, at: Vector2) -> Vector2:
	var box := puzzle.pieces[piece].outline.bounds(lies[piece].angle_deg)
	var low := frames.field.position - box.position
	var high := frames.field.end - box.end
	return Vector2(_between(at.x, low.x, high.x), _between(at.y, low.y, high.y))


static func _between(at: float, low: float, high: float) -> float:
	return (low + high) / 2.0 if low > high else clampf(at, low, high)


## The pointer takes the top piece it stands on, else the one with the nearest outline within reach.
func _pick_up(events: Array[ShapeEvent]) -> void:
	var body := pointer - Vector2(0, Constants.BODY_STAND_SHARE * Constants.PICKUP_REACH)
	var best := -1
	var best_on := false
	var best_distance := INF
	for i in lies.size():
		var lie := lies[i]
		if lie.state == Lie.State.LOCKED:
			continue
		var outline := puzzle.pieces[i].outline
		var distance := minf(outline.distance_to(pointer, lie.pos, lie.angle_deg),
			outline.distance_to(body, lie.pos, lie.angle_deg))
		if distance > Constants.PICKUP_REACH * tuning.grab_range:
			continue
		var on := outline.contains(pointer, lie.pos, lie.angle_deg)
		# Among the pieces stood on, only the layer counts.
		var rank := 0.0 if on else distance
		var higher := best >= 0 and lie.layer > lies[best].layer
		if best < 0 or (on and not best_on) or (on == best_on and
				(rank < best_distance or (rank == best_distance and higher))):
			best = i
			best_on = on
			best_distance = rank
	if best < 0:
		return
	held = best
	lies[best].state = Lie.State.HELD
	_grab = pointer - lies[best].pos
	events.append(ShapeEvent.new(ShapeEvent.Kind.PICKUP, best))


## A drop near a free target that fits snaps in; elsewhere on the board it is wrong; off the board it just lies.
func _drop(events: Array[ShapeEvent]) -> void:
	var piece := held
	var lie := lies[piece]
	held = -1
	_put_on_top(lie)
	# The same question drop_slot() answers while the piece is still in hand.
	var slot := _matching_slot(piece)
	if slot >= 0:
		lie.state = Lie.State.LOCKED
		lie.slot = slot
		lie.pos = target_at(slot)
		lie.angle_deg = Outline.snap_angle_deg(
			lie.angle_deg, _fit_angle(piece, slot), puzzle.pieces[piece].outline.symmetry_deg())
		events.append(ShapeEvent.new(ShapeEvent.Kind.SNAP, piece))
	elif frames.board_frame.has_point(lie.pos):
		lie.state = Lie.State.WRONG
		events.append(ShapeEvent.new(ShapeEvent.Kind.WRONG, piece))
	else:
		lie.state = Lie.State.LOOSE


## The angle at which the piece fills the slot, or NAN when their outlines are not twins.
func _fit_angle(piece: int, slot: int) -> float:
	var turn := puzzle.pieces[piece].outline.turn_onto(puzzle.pieces[slot].outline)
	return NAN if turn < 0 else puzzle.pieces[slot].target_angle_deg + turn


## The fitting angle of a slot no piece has filled yet, else NAN.
func _free_angle(piece: int, slot: int) -> float:
	if lies.any(func(other: Lie) -> bool: return other.slot == slot):
		return NAN
	return _fit_angle(piece, slot)


## The nearest free target the piece is close enough to, in place and angle, or -1.
func _matching_slot(piece: int) -> int:
	var outline := puzzle.pieces[piece].outline
	var lie := lies[piece]
	var best := -1
	var best_distance := tuning.fit_distance * 2 * outline.radius
	for slot in lies.size():
		var angle := _free_angle(piece, slot)
		if is_nan(angle):
			continue
		var distance := lie.pos.distance_to(target_at(slot))
		var error := Outline.angle_error_deg(lie.angle_deg, angle, outline.symmetry_deg())
		if distance <= best_distance and error <= tuning.fit_angle_deg:
			best = slot
			best_distance = distance
	return best
