## What the player's controls show during one step. Every input device is turned into this.
extends RefCounted

## Where the pointer is pushed; a length over 1 counts as 1.
var move: Vector2 = Vector2.ZERO
## The turn buttons: 1 clockwise, -1 counter-clockwise, 0 neither.
var turn_buttons: int = 0
## A gamepad's right stick, sideways: -1 to 1, right is clockwise.
var turn_stick: float = 0.0
## Whether the Grab/Drop button is down. The rules act when it goes down.
var grab: bool = false
