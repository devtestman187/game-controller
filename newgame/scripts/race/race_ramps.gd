## The ramps as they are seen: a purple wedge with side walls that lean in, white edges, two arrows and a shadow, and
## the slope that the cars on it ride. Where a ramp is comes from the rules' track; only its shape is made here.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const RampSpec := preload("res://scripts/rally/rally_ramp.gd")
const Map := preload("res://scripts/race/race_map.gd")
const Reach := preload("res://scripts/race/race_ramp_reach.gd")

## A ramp is as long as the speed scene's. It is higher than there, so that from close behind and above it still
## reads as something to drive up.
const LONG_UNITS := Reach.RAMP_UNITS
const LONG_TILES := LONG_UNITS / Map.UNITS_PER_TILE
const HEIGHT := 1.6
## The foot's edge stands this far over the ground, clear of the road.
const FOOT_HEIGHT := 0.05
## The side walls slope so that the camera above sees them and not only their edges: at the lip each stands this far in
## from its foot. The outer one's foot is on the road's edge and the inner one's on the road's middle, so that nothing
## reaches past the road or onto the half where cars drive past on the ground.
const BEVEL_UNITS := 0.55
## Pieces along the ramp: it follows the bend, and each is a shade lighter than the one below.
const PIECES := 6
## The white edge at the lip, and how far it and the arrows lie over the slope. The sides have no white frame: framed,
## the ramp reads as a card painted on the road.
const LIP_UNITS := 0.35
const LIP_OVER := 0.04
## The shadow lies over the road's dashes, reaches this far past the lip and this far out from the ramp's inner side.
const SHADE_HEIGHT := 0.075
const SHADE_PAST_UNITS := 1.8
const SHADE_OUT_UNITS := 0.6
## Purple as before, dark at the foot and light at the lip; orange stays the boost pads' color.
const LOW_COLOR := Color("#6a48b0")
const HIGH_COLOR := Color("#bda2f4")
const WALL_COLOR := Color("#3b2370")
const BACK_COLOR := Color("#35215f")
const SHADE_COLOR := Color("#aaa08f")
## The arrows: how far up the slope each begins (a share of it) and how wide its wings are, in tiles.
const ARROWS_AT: Array[float] = [0.14, 0.52]
const ARROW_WING_TILES := 0.32

var _track: RallyTrack
var _m := Models.Mesher.new()


func _init(track: RallyTrack) -> void:
	_track = track


## All the track's ramps in one surface.
func mesh(material: Material) -> ArrayMesh:
	for ramp: RampSpec in _track.ramps:
		_add(ramp)
	return _m.mesh(material)


## How a car on the ground stands on a ramp: (the height of its middle, its nose-up angle in radians), and zero
## off the ramps. The car is at (x, y) in tiles, heads `yaw`, and its axles are `half_base` units from its middle.
static func stance(track: RallyTrack, at: Vector2, yaw: float, half_base: float, near: Reach = null) -> Vector2:
	# Finding the nearest point of the road is the dear part, and most places are nowhere near a ramp.
	if near != null and not near.possible(at):
		return Vector2.ZERO
	var progress := track.nearest_progress(at.x, at.y)
	for ramp: RampSpec in track.ramps:
		var to_lip := fposmod(ramp.lip_progress - progress, track.length())
		var middle := LONG_UNITS - to_lip * Map.UNITS_PER_TILE
		# Short of the ramp by more than an axle, neither is on it, and the side, which takes a search, does not matter.
		if to_lip > track.length() / 2.0 or middle + half_base <= 0.0:
			continue
		if track.lateral_offset(at.x, at.y) * ramp.side <= 0.0:
			continue
		var tangent := track.tangent_at(progress)
		var reach := half_base * cos(angle_difference(atan2(tangent.y, tangent.x), yaw))
		var front := _slope(middle + reach)
		var rear := _slope(middle - reach)
		if front > 0.0 or rear > 0.0:
			return Vector2((front + rear) / 2.0, atan2(front - rear, 2.0 * half_base))
	return Vector2.ZERO


# The height of the slope this many units past the foot; past the lip it goes on, for a front wheel over the edge.
static func _slope(along_units: float) -> float:
	return HEIGHT * maxf(along_units, 0.0) / LONG_UNITS


func _add(ramp: RampSpec) -> void:
	var half := ramp.side * _track.road_width / 2.0
	var start := ramp.lip_progress - LONG_TILES
	for i in PIECES:
		var span := Vector2(i, i + 1) / PIECES
		_slab(start, span, half, LOW_COLOR.lerp(HIGH_COLOR, float(i) / (PIECES - 1)))
		# The wall on the road's middle, then the outer wall on its edge.
		_wall(start, span, Vector2(_bevel(span.x, half), _bevel(span.y, half)), Vector2.ZERO, -signf(half))
		_wall(start, span, Vector2(_outer(span.x, half), _outer(span.y, half)), Vector2(half, half), signf(half))
	_slab(start, Vector2(1.0 - LIP_UNITS / LONG_UNITS, 1.0), half, Color.WHITE, LIP_OVER)
	_back(ramp.lip_progress, half)
	_arrows(start, half * 0.5)
	_shade(start, ramp.lip_progress, half)


# How far the top's edges stand in from their walls' feet, a share u of the way up: tiles toward the ramp's side.
func _bevel(u: float, half: float) -> float:
	return signf(half) * u * BEVEL_UNITS / Map.UNITS_PER_TILE


# The top's outer edge, a share u of the way up: tiles right of the middle.
func _outer(u: float, half: float) -> float:
	return half - _bevel(u, half)


# A piece of the slope between the two walls' tops. span is (from, to) as shares of the way up.
func _slab(start: float, span: Vector2, half: float, color: Color, over := 0.0) -> void:
	_m.quad([_on_slope(start, span.x, _bevel(span.x, half), over), _on_slope(start, span.x, _outer(span.x, half), over),
		_on_slope(start, span.y, _outer(span.y, half), over), _on_slope(start, span.y, _bevel(span.y, half), over)], color)


# A side wall from the top's edge down to the ground, facing the way `way` points (1 right, -1 left). top and foot are
# its two edges' places across the road at the piece's lower and upper end, in tiles.
func _wall(start: float, span: Vector2, top: Vector2, foot: Vector2, way: float) -> void:
	var out := _point(start, way, 0.0) - _point(start, 0.0, 0.0)
	_m.quad([_on_slope(start, span.x, top.x), _on_slope(start, span.y, top.y),
		_point(start + span.y * LONG_TILES, foot.y, 0.0), _point(start + span.x * LONG_TILES, foot.x, 0.0)], WALL_COLOR,
		out.normalized() + Vector3.UP)


# The high end, which faces the way the cars fly.
func _back(lip: float, half: float) -> void:
	var tangent: RallyVec = _track.tangent_at(lip)
	_m.quad([_point(lip, _bevel(1.0, half), HEIGHT), _point(lip, _outer(1.0, half), HEIGHT), _point(lip, half, 0.0),
		_point(lip, 0.0, 0.0)], BACK_COLOR, Vector3(tangent.x, 0, tangent.y))


# Two white arrows up the slope.
func _arrows(start: float, middle: float) -> void:
	for u: float in ARROWS_AT:
		for wing: float in [-ARROW_WING_TILES, ARROW_WING_TILES]:
			_m.quad([_on_slope(start, u + 0.3, middle, LIP_OVER), _on_slope(start, u + 0.08, middle + wing, LIP_OVER),
				_on_slope(start, u - 0.06, middle + wing, LIP_OVER), _on_slope(start, u + 0.14, middle, LIP_OVER)],
				Color.WHITE)


# On the road past the lip and beside the ramp's inner side, wider where the ramp is higher.
func _shade(start: float, lip: float, half: float) -> void:
	var past := lip + SHADE_PAST_UNITS / Map.UNITS_PER_TILE
	var wide := -signf(half) * SHADE_OUT_UNITS / Map.UNITS_PER_TILE
	_m.quad([_point(start, 0.0, SHADE_HEIGHT), _point(lip, wide, SHADE_HEIGHT), _point(past, wide, SHADE_HEIGHT),
		_point(past, 0.0, SHADE_HEIGHT)], SHADE_COLOR)
	_m.quad([_point(lip, 0.0, SHADE_HEIGHT), _point(past, 0.0, SHADE_HEIGHT), _point(past, half, SHADE_HEIGHT),
		_point(lip, half, SHADE_HEIGHT)], SHADE_COLOR)


# A point of the slope, a share u of the way up it, and `over` units above it.
func _on_slope(start: float, u: float, lateral: float, over := 0.0) -> Vector3:
	return _point(start + u * LONG_TILES, lateral, lerpf(FOOT_HEIGHT, HEIGHT, u) + over)


func _point(progress: float, lateral: float, height: float) -> Vector3:
	return Map.on_road(_track, progress, lateral, height)
