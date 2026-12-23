## The cap: four rows of thick shingles with a ragged lower edge, the housing that holds the axle, and the trophy's
## flag on top.
extends RefCounted

const Plan := preload("res://scripts/shape/models/windmill_plan.gd")
const Mesher := preload("res://scripts/shape/models/block_mesher.gd")


static func _skin(u: float, y: float, lift: float) -> Vector3:
	var up := clampf((y - Plan.EAVES) / (Plan.ROOF_TOP - Plan.EAVES), -0.1, 1.0)
	return Plan.on_sides(u, y - lift * 0.35, lerpf(9.9, 1.1, up) + lift)


static func roof(m: Mesher, dice: RandomNumberGenerator) -> void:
	m.part = Plan.CAP
	Plan.band(m, _skin, Vector2(Plan.EAVES, Plan.ROOF_TOP), Plan.RED.darkened(0.3))
	for s in Plan.SIDES:
		m.tri([Plan.on_sides(s, Plan.EAVES, 9.9), Plan.on_sides(s + 0.9999, Plan.EAVES, 9.9), Vector3(0, Plan.EAVES, 0)],
			Vector3(0, 30, 0), Plan.TIMBER.darkened(0.3))
	_shingles(m, dice)
	_axle_house(m)


static func _shingles(m: Mesher, dice: RandomNumberGenerator) -> void:
	var tiers: Array[Vector2] = [Vector2(27.2, 32.4), Vector2(31.6, 36.8), Vector2(36.0, 40.9), Vector2(40.1, 44.6)]
	var tones: Array[Color] = [Plan.RED, Plan.RED.lightened(0.09), Plan.RED.darkened(0.1)]
	var tone := 0
	m.closed_top = false
	m.top_light = 0.74
	for t in tiers.size():
		var pieces := 16 if t < 2 else 8
		var step := float(Plan.SIDES) / pieces
		for i in pieces:
			tone += dice.randi_range(1, 2)
			var middle := i * step + (0.0 if t % 2 == 0 or pieces == 8 else 0.25) + Plan.SIDES
			var low := tiers[t].x + dice.randf_range(-0.5, 0.4)
			m.block(_skin, Vector4(middle - step * 0.5 + 0.012, middle + step * 0.5 - 0.012, low, tiers[t].y),
				Vector2(1.25, 0.25), 0.3, tones[tone % 3])
	m.closed_top = true
	m.top_light = 1.0


static func _axle_house(m: Mesher) -> void:
	m.place = Plan.axle_place()
	m.prism([Vector2(-3.1, -4.6), Vector2(3.1, -4.6), Vector2(3.1, 1.2), Vector2(0, 4.2), Vector2(-3.1, 1.2)],
		Vector3(-13.4, -2.4, 0.0), Plan.TIMBER, false, true)
	m.prism([Vector2(-4.1, -0.4), Vector2(0, 3.7), Vector2(4.1, -0.4), Vector2(4.1, 1.1), Vector2(0, 5.2),
		Vector2(-4.1, 1.1)], Vector3(-14.2, -2.0, 0.25), Plan.RED.lightened(0.05), true)
	m.place = Transform3D.IDENTITY


## Only on a trophy: a pole on the roof with a big pennant in the winner's color.
static func flag(m: Mesher) -> void:
	m.part = Plan.CAP
	m.trophy_only = 1.0
	var at := Vector3(0, 0, -2.4)
	m.rod([at + Vector3(0, 43, 0), at + Vector3(0, 68, 0)], 0.6, Plan.CREAM, 6)
	# Three planes that fold a little, as cloth in the wind, seen from both sides.
	var xs: Array[float] = [-0.3, -5.2, -10.4, -15.6]
	var zs: Array[float] = [0.0, 0.9, -0.5, 0.5]
	var tops: Array[float] = [67.6, 66.8, 65.4, 62.6]
	var bottoms: Array[float] = [55.4, 56.6, 58.8, 61.6]
	for face: float in [1.0, -1.0]:
		for i in 3:
			m.accent = 1.0 if i != 1 else 1.12
			m.quad([at + Vector3(xs[i], tops[i], zs[i]), at + Vector3(xs[i + 1], tops[i + 1], zs[i + 1]),
				at + Vector3(xs[i + 1], bottoms[i + 1], zs[i + 1]), at + Vector3(xs[i], bottoms[i], zs[i])],
				Vector3(-6, 60, -60.0 * face), Plan.BLUE)
	m.accent = 0.0
	m.trophy_only = 0.0
