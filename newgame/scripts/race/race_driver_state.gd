## What one driver shows, as race_reaction.gd keeps it. A view only reads it.
extends RefCounted

## In order of strength: a later one takes over an earlier one at once.
enum Kind { PLAIN, TURN, GAIN, BUMP, BUMPED, WIN }

var kind := Kind.PLAIN
## Seconds since `kind` began, for the poses to move with.
var since_s := 0.0
## The inside of the bend the driver leans to: -1 left, 1 right, 0 with no lean.
var side := 0
## How far the lean is eased in, 0..1.
var turn := 0.0

# The road still asks for the lean: it goes on at the looser of the two limits.
var leaning := false
# The place as last seen, how long it has held, and the last one that held long enough to count.
var seen_place := 0
var held_s := 0.0
var settled_place := 0
# Time until this car may show another gain.
var gain_wait_s := 0.0


## Starts `what`, unless it is showing already.
func show(what: Kind) -> void:
	if kind != what:
		kind = what
		since_s = 0.0
