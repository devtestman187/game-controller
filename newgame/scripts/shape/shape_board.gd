## The rules of one board and its hands, in seat order: moving, picking up, turning and dropping. Positions are field
## units. There is no clock here: a round (shape_round.gd) or a match (shape_match.gd) steps the board and decides
## when it ends. Hands pass through each other. What a hand holds is kept by the hand, not by the piece, so that one
## piece can later have two holders.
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
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Twins := preload("res://scripts/shape/shape_twins.gd")
const Reach := preload("res://scripts/shape/shape_reach.gd")

var puzzle: Puzzle
## Which piece fits where.
var twins: Twins
## What the sliders set, for this round.
var tuning: Tuning
## The part of the field this round is played in.
var frames: Frames
## Where each piece is, in the puzzle's order.
var lies: Array[Lie] = []
## One per player on this board, in seat order; one unless seat_hands() made more.
var hands: Array[Hand] = []
## The pieces that snapped in, by their index in the puzzle, first placed first.
var placed_order: Array[int] = []
## The first hand's, for a board with one player.
var pointer: Vector2:
	get:
		return hands[0].pointer
	set(value):
		hands[0].pointer = value
var held: int:
	get:
		return hands[0].held
	set(value):
		hands[0].held = value

## The layer the next piece put down gets: above every other.
var _next_layer: int = 0
var _reach: Reach


## Without frames: the whole board and tray. Two boards of one puzzle share one table of twins.
func _init(of_puzzle: Puzzle, rng: RandomNumberGenerator, of_frames: Frames = null,
		of_tuning: Tuning = null, of_twins: Twins = null) -> void:
	twins = Twins.new(of_puzzle) if of_twins == null else of_twins
	tuning = Tuning.new() if of_tuning == null else of_tuning
	puzzle = of_puzzle
	frames = Frames.new() if of_frames == null else of_frames
	# With a shelf only the deal's angles count: the first drawing, however it would lie in a tray.
	var attempts := Constants.DEAL_ATTEMPTS if frames.shelf == null else 1
	lies = Deal.deal(puzzle, rng, frames.tray_frame, attempts)
	_next_layer = lies.size()
	if frames.shelf != null:
		for piece in lies.size():
			_shelve(piece)
	_reach = Reach.new(puzzle, lies, hands, frames.shelf, tuning)
	seat_hands(1)


## Gives the board this many hands, before the first step. One starts at the frames' start; several stand above each
## other around it.
func seat_hands(count: int) -> void:
	hands.clear()
	var room := frames.field.size.y - 2 * Constants.POINTER_RADIUS
	var gap := minf(Constants.HAND_GAP, room / count)
	for i in count:
		var hand := Hand.new()
		var offset := Vector2(0, (i - (count - 1) / 2.0) * gap)
		hand.pointer = frames.start if count == 1 else _pointer_in_field(frames.start + offset)
		hands.append(hand)


## A player who leaves puts their piece down where it is.
func leave(index: int) -> void:
	_let_go(hands[index])
	hands[index].away = true
	hands[index].grab_down = false


## And comes back with an empty hand.
func come_back(index: int) -> void:
	hands[index].away = false


## Grows whenever a piece that no hand has comes to lie otherwise (shape_lie.gd).
func changes() -> int:
	var sum := 0
	for lie in lies:
		sum += lie.changes
	return sum


## The shelf cell this hand would take, for its frame, or -1. Asked each picture, and worked out again only when its
## pointer or a piece has moved.
func cell_for(index: int = 0) -> int:
	var hand := hands[index]
	if frames.shelf == null or hand.held >= 0:
		return -1
	var now := changes()
	if hand.pointer != hand.cell_at or now != hand.cell_changes:
		hand.cell_at = hand.pointer
		hand.cell_changes = now
		hand.cell = _reach.what(hand.pointer).y
	return hand.cell


## Where a piece's target is in the field.
func target_at(slot: int) -> Vector2:
	return Constants.BOARD.position + puzzle.pieces[slot].target


func placed_count() -> int:
	var count := 0
	for lie in lies:
		count += int(lie.state == Lie.State.LOCKED)
	return count


func step(dt_s: float, controls: Controls) -> Array[ShapeEvent]:
	var all: Array[Controls] = [controls]
	return step_hands(dt_s, all)


## One step for every hand, lower seats first, so of two hands grabbing one piece the lower seat gets it. The controls
## are in the hands' order; an away hand does nothing.
func step_hands(dt_s: float, controls: Array[Controls]) -> Array[ShapeEvent]:
	var dt := clampf(dt_s, 0.0, Constants.MAX_STEP_S)
	for lie in lies:
		if lie.state == Lie.State.WRONG:
			lie.wrong_s += dt
	var held_before: Array[int] = []
	for hand in hands:
		held_before.append(hand.held)
	var events: Array[ShapeEvent] = []
	for i in mini(controls.size(), hands.size()):
		if not hands[i].away:
			_step_hand(hands[i], controls[i], dt, events)
	for i in hands.size():
		_update_hint(hands[i], held_before[i], dt)
	return events


func _step_hand(hand: Hand, controls: Controls, dt: float, events: Array[ShapeEvent]) -> void:
	var pressed := controls.grab and not hand.grab_down
	hand.grab_down = controls.grab
	hand.turning = false
	_move(hand, controls.move.limit_length() * tuning.stick_speed_per_s * dt)
	if hand.held >= 0:
		_turn(hand, controls, dt)
	if pressed:
		if hand.held >= 0:
			_drop(hand, events)
		else:
			_pick_up(hand, events)


## The wait starts with the first step after the one that picked the piece up.
func _update_hint(hand: Hand, held_before: int, dt: float) -> void:
	if hand.held < 0 or hand.held != held_before:
		hand.held_s = 0.0
		hand.hint_slot = -1
		return
	hand.held_s += dt
	hand.hint_slot = nearest_free_slot(hand.held) if hand.held_s >= Constants.HINT_DELAY_S else -1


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
func drop_slot(index: int = 0) -> int:
	var piece := hands[index].held
	return -1 if piece < 0 else _matching_slot(piece)


## Every hand lets go where it is, without judging the place, and no hint stays.
func put_down() -> void:
	for hand in hands:
		_let_go(hand)


func _let_go(hand: Hand) -> void:
	hand.turning = false
	hand.hint_slot = -1
	hand.held_s = 0.0
	if hand.held < 0:
		return
	if _over_shelf(lies[hand.held]):
		_shelve(hand.held)
	else:
		lies[hand.held].state = Lie.State.LOOSE
	_put_on_top(lies[hand.held])
	hand.held = -1
	hand.note(Hand.Happening.DROPPED)


func _put_on_top(lie: Lie) -> void:
	lie.layer = _next_layer
	_next_layer += 1


func _move(hand: Hand, push: Vector2) -> void:
	if hand.held < 0:
		hand.pointer = _pointer_in_field(hand.pointer + push)
		return
	var lie := lies[hand.held]
	lie.pos = _inside_field(hand.held, lie.pos + push)
	hand.pointer = _pointer_in_field(lie.pos + hand.grip)


func _turn(hand: Hand, controls: Controls, dt: float) -> void:
	var turn := controls.turn_buttons * Constants.ROTATION_SPEED_DEG_PER_S * dt
	var past := absf(controls.turn_stick) - Constants.STICK_DEAD_ZONE
	if past > 0:
		var push := minf(past / (1.0 - Constants.STICK_DEAD_ZONE), 1.0)
		var most := Constants.ROTATION_SPEED_DEG_PER_S * Constants.STICK_TURN_FACTOR * dt
		turn += signf(controls.turn_stick) * push * most
	if turn == 0:
		return
	hand.turning = true
	var lie := lies[hand.held]
	lie.angle_deg = fposmod(lie.angle_deg + turn, 360.0)
	# A turned outline can be wider than before.
	var inside := _inside_field(hand.held, lie.pos)
	if inside != lie.pos:
		lie.pos = inside
		hand.pointer = _pointer_in_field(inside + hand.grip)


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


## The pointer takes what is within its reach: a loose piece, or one out of its cell, in full size into the hand.
func _pick_up(hand: Hand, events: Array[ShapeEvent]) -> void:
	var choice := _reach.what(hand.pointer)
	var best := choice.x
	if choice.y >= 0:
		best = frames.shelf.pieces[choice.y]
		lies[best].pos = _inside_field(best, hand.pointer)
	if best < 0:
		hand.empty_grabs += 1
		return
	hand.held = best
	hand.weight = Hand.weight_of(Hand.area_of(puzzle.pieces[best].outline))
	lies[best].state = Lie.State.HELD
	hand.grip = hand.pointer - lies[best].pos
	events.append(ShapeEvent.new(ShapeEvent.Kind.PICKUP, best))


func _over_shelf(lie: Lie) -> bool:
	return frames.shelf != null and frames.shelf.rect.has_point(lie.pos)


## Into its own cell, keeping its angle.
func _shelve(piece: int) -> void:
	lies[piece].state = Lie.State.ON_SHELF
	lies[piece].pos = frames.shelf.cells[frames.shelf.pieces.find(piece)].get_center()


## A drop near a free target that fits snaps in; elsewhere on the board it is wrong; off the board it just lies.
func _drop(hand: Hand, events: Array[ShapeEvent]) -> void:
	var piece := hand.held
	var lie := lies[piece]
	hand.held = -1
	hand.turning = false
	_put_on_top(lie)
	# The same question drop_slot() answers while the piece is still in hand.
	var slot := _matching_slot(piece)
	if slot >= 0:
		lie.state = Lie.State.LOCKED
		lie.slot = slot
		lie.pos = target_at(slot)
		lie.angle_deg = Outline.snap_angle_deg(
			lie.angle_deg, twins.angle(piece, slot), puzzle.pieces[piece].outline.symmetry_deg())
		events.append(ShapeEvent.new(ShapeEvent.Kind.SNAP, piece))
		placed_order.append(piece)
		hand.note(Hand.Happening.PLACED)
	elif _over_shelf(lie):
		_shelve(piece)
		hand.note(Hand.Happening.DROPPED)
	elif frames.board_frame.has_point(lie.pos):
		lie.state = Lie.State.WRONG
		events.append(ShapeEvent.new(ShapeEvent.Kind.WRONG, piece))
		hand.note(Hand.Happening.WRONG)
	else:
		lie.state = Lie.State.LOOSE
		hand.note(Hand.Happening.DROPPED)


## The fitting angle of a slot no piece has filled yet, else NAN.
func _free_angle(piece: int, slot: int) -> float:
	var angle := twins.angle(piece, slot)
	# Most slots are no twin's: only then is it worth a look who lies there.
	if not is_nan(angle):
		for other in lies:
			if other.slot == slot:
				return NAN
	return angle


## The nearest free target the piece is close enough to, in place and angle, or -1.
func _matching_slot(piece: int) -> int:
	var outline := puzzle.pieces[piece].outline
	var lie := lies[piece]
	var best := -1
	var best_distance := tuning.fit_distance * 2 * outline.radius
	for slot in lies.size():
		var distance := lie.pos.distance_to(target_at(slot))
		if distance > best_distance:
			continue
		var angle := _free_angle(piece, slot)
		if not is_nan(angle) and Outline.angle_error_deg(lie.angle_deg, angle, outline.symmetry_deg()) \
				<= tuning.fit_angle_deg:
			best = slot
			best_distance = distance
	return best
