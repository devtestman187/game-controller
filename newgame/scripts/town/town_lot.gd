## Where everything of one player's lot stands, in the world's units (a race car is 1.9 wide).
extends RefCounted

var middle_x := 0.0
## The newest reward, and the empty stand of a lot without one.
var newest := Vector3.ZERO
var newest_scale := 0.0
## Up to three older rewards, the newer first.
var older: Array[Vector3] = []
var older_scale := 0.0
var toy := Vector3.ZERO
var toy_scale := 0.0
## The middle of the card with the name and points; the card itself is flat on the screen.
var card := Vector3.ZERO
## The middle of the "+2" sign.
var more := Vector3.ZERO
## Corners that must be on the screen.
var corners: Array[Vector3] = []
