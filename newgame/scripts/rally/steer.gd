## What a car is told to do this step. The rules never know where it comes from.
extends RefCounted

enum Kind { LEFT, NONE, RIGHT }


## -1, 0 or 1.
static func sign_of(steer: Kind) -> int:
	# The enum counts from 0 in the order left, none, right.
	return steer - Kind.NONE


## A gamepad dx (any whole number): below 0 is left, above 0 is right.
static func from_dx(dx: int) -> Kind:
	if dx < 0:
		return Kind.LEFT
	return Kind.RIGHT if dx > 0 else Kind.NONE
