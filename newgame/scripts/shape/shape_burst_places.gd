## Where the three bursts open in the game, as wide as the closest view allows: pink up left past the board's edge,
## blue to the right of what stands, gold high on the right. On a narrower screen they move in and get smaller.
extends RefCounted

const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")

## Each burst where a wide screen lets it be: middle (x, y) and reach, in board units around the board's middle.
const WIDE: Array[Vector3] = [Vector3(-38, 13, 26), Vector3(47, -3, 20), Vector3(34, 19, 19)]
## The blue one gets smaller before its middle comes further in than this, so that what stands covers little of it.
const BLUE_LEAST_X := 43.0
## But never smaller than this: on half a screen it comes further in, behind what stands.
const BLUE_LEAST_REACH := 13.0
## How far each burst's sparks go left, right and up of its middle, times its reach: a ball's widest spark is 1.07; the
## second one's ring goes 1.31 left and 1.27 right.
const SPREAD: Array[Vector3] = [Vector3(1.07, 1.07, 1.07), Vector3(1.31, 1.27, 1.07), Vector3(1.07, 1.07, 1.07)]
## Kept free at the screen's edge for a spark's own glow.
const GLOW_UNITS := 1.0


## open: the part of the stage (y up) that the closest view shows; gold_open: what stays on the screen while the view
## glides home. Only its sides count: the gold one's trails still fall then, and by then its top has sunk. Returns
## middle x, y, opening time and reach for each.
static func places(open: Rect2, gold_open: Rect2) -> PackedVector4Array:
	var out := PackedVector4Array()
	for n in WIDE.size():
		var room := gold_open if n == 2 else open
		var spread := SPREAD[n]
		var reach := minf(WIDE[n].z, (room.size.x - 2.0 * GLOW_UNITS) / (spread.x + spread.y))
		if n == 1:
			reach = minf(reach, maxf((room.end.x - GLOW_UNITS - BLUE_LEAST_X) / spread.y, BLUE_LEAST_REACH))
		var x := clampf(WIDE[n].x, room.position.x + spread.x * reach + GLOW_UNITS,
			room.end.x - spread.y * reach - GLOW_UNITS)
		var y := minf(WIDE[n].y, open.end.y - spread.z * reach - GLOW_UNITS)
		out.append(Vector4(x, y, Fireworks.PLACES[n].z, reach))
	return out
