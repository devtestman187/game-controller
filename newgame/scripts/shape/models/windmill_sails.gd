## The four sails and the hub that holds them.
extends RefCounted

const Plan := preload("res://scripts/shape/models/windmill_plan.gd")
const Mesher := preload("res://scripts/shape/models/block_mesher.gd")


static func sails(m: Mesher) -> void:
	var order: Array[int] = [Plan.SAIL_UP, Plan.SAIL_RIGHT, Plan.SAIL_DOWN, Plan.SAIL_LEFT]
	var colors: Array[Color] = [Plan.YELLOW, Plan.TEAL, Plan.PINK, Plan.SLATE]
	for i in 4:
		m.part = order[i]
		var turn := Basis(Vector3.BACK, -PI / 2.0 * i) * Basis(Vector3.UP, deg_to_rad(7.0))
		m.place = Plan.axle_place() * Transform3D(turn, Vector3.ZERO)
		_sail(m, colors[i])
	m.place = Transform3D.IDENTITY


## One sail upward from the hub: a frame with bars in the piece's color, and light cloth behind them.
static func _sail(m: Mesher, color: Color) -> void:
	var from := Plan.SAIL_FROM
	var reach := Plan.SAIL_REACH
	var cloth := color.lightened(0.32)
	# Daylight comes through the cloth a little.
	m.glow = 0.8
	for face: float in [1.0, -1.0]:
		var z := 0.3 * face
		m.quad([Vector3(-3.4, from, z), Vector3(3.4, from, z), Vector3(3.4, reach - 0.5, z), Vector3(-3.4, reach - 0.5, z)],
			Vector3(0, 10, -face), cloth, [0.86, 0.86, 1.0, 1.0])
	m.glow = 0.0
	m.back_face = true
	for x: float in [-3.35, 3.35]:
		m.bar(Vector2(x, from), Vector2(x, reach), 1.3, Vector3(-0.75, 0.95, 0.25), color)
	m.bar(Vector2(0, from), Vector2(0, reach - 1.0), 1.0, Vector3(-0.55, 0.7, 0.0), color)
	for y: float in [10.6, 14.5]:
		m.bar(Vector2(-2.7, y), Vector2(2.7, y), 0.9, Vector3(-0.5, 0.6, 0.0), color)
	m.accent = 1.0
	m.bar(Vector2(-2.7, reach - 0.7), Vector2(2.7, reach - 0.7), 1.4, Vector3(-0.75, 0.9, 0.2), color)
	m.accent = 0.0
	m.back_face = false


## A twelve-sided wooden disk with an iron ring and a light peg.
static func hub(m: Mesher) -> void:
	m.part = Plan.HUB_PART
	m.place = Plan.axle_place() * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	var wood := Plan.BROWN
	var iron := Plan.IRON
	var peg := Plan.HONEY
	m.lathe([Vector2(0.0, -1.7), Vector2(5.9, -1.7), Vector2(6.4, -1.2), Vector2(6.4, 1.5), Vector2(5.7, 2.2),
		Vector2(3.9, 2.2)], [wood.darkened(0.2), wood, wood, wood.lightened(0.16), wood], 12, true, PI / 12)
	m.lathe([Vector2(3.9, 2.2), Vector2(3.9, 3.2), Vector2(3.5, 3.6), Vector2(2.4, 3.6)], [iron, iron.lightened(0.2), iron],
		12, true, PI / 12)
	m.lathe([Vector2(2.4, 3.6), Vector2(2.4, 4.8), Vector2(1.9, 5.3), Vector2(0.0, 5.3)], [peg, peg.lightened(0.2), peg],
		8, true, PI / 8)
	m.place = Transform3D.IDENTITY
