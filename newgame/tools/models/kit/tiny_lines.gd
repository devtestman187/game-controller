## For the tiny size (block_mesher.gd): outlines, profiles and paths without the points that lie nearly straight
## between their neighbors.
extends RefCounted


## How much a placing stretches, at its widest.
static func stretch_of(basis: Basis) -> float:
	return maxf(maxf(basis.x.length(), basis.y.length()), maxf(basis.z.length(), 0.001))


## The closed line without the corners that lie nearly on the way between their two neighbors.
static func outline(line: PackedVector2Array, near: float) -> PackedVector2Array:
	var out := line.duplicate()
	var i := 0
	while i < out.size() and out.size() > 3:
		var before := out[posmod(i - 1, out.size())]
		var after := out[(i + 1) % out.size()]
		if Geometry2D.get_closest_point_to_segment(out[i], before, after).distance_to(out[i]) < near:
			out.remove_at(i)
		i += 1
	return out


## A lathe's profile without the points nearly straight between two stretches of one color. paints are the lathe's (the
## last goes on); each comes in empty and gets one color for each stretch left.
static func profile(line: PackedVector2Array, paints: Array[Color], colors: Array[Color],
		near: float) -> PackedVector2Array:
	var out := line.duplicate()
	for stretch in out.size() - 1:
		colors.append(paints[mini(stretch, paints.size() - 1)])
	var i := 1
	while i < out.size() - 1:
		if colors[i - 1].is_equal_approx(colors[i]) \
				and Geometry2D.get_closest_point_to_segment(out[i], out[i - 1], out[i + 1]).distance_to(out[i]) < near:
			out.remove_at(i)
			colors.remove_at(i)
		i += 1
	return out


static func path(line: PackedVector3Array, near: float) -> PackedVector3Array:
	var out := line.duplicate()
	var i := 1
	while i < out.size() - 1:
		if Geometry3D.get_closest_point_to_segment(out[i], out[i - 1], out[i + 1]).distance_to(out[i]) < near:
			out.remove_at(i)
		i += 1
	return out
