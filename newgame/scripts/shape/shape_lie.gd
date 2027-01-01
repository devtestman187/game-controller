## Where one piece is now, in field units.
extends RefCounted

## WRONG: dropped on the board in a wrong spot; it stays there and can be taken again. LOCKED: in its target.
## ON_SHELF: in its cell of the shelf (shape_shelf.gd), and pos is that cell's middle.
enum State { TRAY, HELD, LOOSE, WRONG, LOCKED, ON_SHELF }

## Grows when the piece comes to lie otherwise: with every new state, and with a new place, angle or layer while no
## hand has it. Who draws the piece compares it; one in a hand is looked at each picture instead.
var changes: int = 0
var state: State = State.TRAY:
	set(value):
		changes += int(value != state)
		state = value
var pos: Vector2 = Vector2.ZERO:
	set(value):
		changes += int(state != State.HELD and value != pos)
		pos = value
## Clockwise.
var angle_deg: float = 0.0:
	set(value):
		changes += int(state != State.HELD and value != angle_deg)
		angle_deg = value
## Pieces with a higher number are drawn over lower ones.
var layer: int = 0:
	set(value):
		changes += int(state != State.HELD and value != layer)
		layer = value
## The index of the piece whose target this one fills, or -1.
var slot: int = -1
