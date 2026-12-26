## Where one piece is now, in field units.
extends RefCounted

## WRONG: dropped on the board in a wrong spot; it stays there and can be taken again. LOCKED: in its target.
## ON_SHELF: in its cell of the shelf (shape_shelf.gd), and pos is that cell's middle.
enum State { TRAY, HELD, LOOSE, WRONG, LOCKED, ON_SHELF }

var state: State = State.TRAY
var pos: Vector2 = Vector2.ZERO
## Clockwise.
var angle_deg: float = 0.0
## Pieces with a higher number are drawn over lower ones.
var layer: int = 0
## The index of the piece whose target this one fills, or -1.
var slot: int = -1
