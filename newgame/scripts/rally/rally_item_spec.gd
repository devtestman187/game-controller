## An item on the road. `progress` is tiles of arc length along the centerline; `lateral` is the offset to the right of
## the heading, in tiles (the road is 2 wide, so -1..1).
extends RefCounted

enum Kind { PAD, BOLT, SHIELD, PUDDLE, CONE }

var kind: Kind
var progress: float
var lateral: float


func _init(what: Kind, at_progress: float, to_right: float = 0.0) -> void:
	kind = what
	progress = at_progress
	lateral = to_right
