## The tower's lower half: four rows of big uneven stones, and the wooden deck with its low rail.
extends RefCounted

const Plan := preload("res://scripts/shape/models/windmill_plan.gd")
const Mesher := preload("res://scripts/shape/models/block_mesher.gd")

const TONES: Array[Color] = [Color("#CDBA94"), Color("#B9A680"), Color("#DCCBA6"), Color("#C4AF86")]
const MORTAR := Color("#7D6C50")


static func _skin(u: float, y: float, lift: float) -> Vector3:
	var widths := Plan.STONE_WIDTH
	for i in widths.size() - 1:
		if y <= widths[i + 1].x or i == widths.size() - 2:
			var width := remap(y, widths[i].x, widths[i + 1].x, widths[i].y, widths[i + 1].y)
			return Plan.on_sides(u, y, width + lift)
	return Vector3.ZERO


## Rows with one block at each corner take turns with rows that have one more between. The dice goes on to the roof.
static func stones(m: Mesher, dice: RandomNumberGenerator) -> void:
	m.part = Plan.TOWER
	var rows: Array[Vector2] = [Vector2(0.4, 4.4), Vector2(4.4, 8.3), Vector2(8.3, 11.9), Vector2(11.9, Plan.STONE_TOP)]
	for row in 3:
		Plan.band(m, _skin, Vector2(Plan.STONE_WIDTH[row].x, Plan.STONE_WIDTH[row + 1].x), MORTAR)
	var tone := 0
	for r in rows.size():
		tone = _row(m, dice, r, rows[r] + Vector2(0.1, -0.1), tone)


## One row of stones; returns the tone the next row goes on from.
static func _row(m: Mesher, dice: RandomNumberGenerator, r: int, y: Vector2, tone: int) -> int:
	var between := r % 2 == 1
	var left := PackedFloat32Array()
	var right := PackedFloat32Array()
	for i in Plan.SIDES:
		left.append(dice.randf_range(0.2, 0.3))
		right.append(dice.randf_range(0.2, 0.3) if between else dice.randf_range(0.42, 0.58))
	for i in Plan.SIDES:
		if not between:
			left[i] = 1.0 - right[posmod(i - 1, Plan.SIDES)]
		var lift := dice.randf_range(0.5, 0.85) + (0.35 if r == 0 else 0.0)
		tone += dice.randi_range(1, 2)
		# Beside the door the blocks end behind its arch.
		var from := i - (0.1 if i == 1 and r < 3 else left[i])
		var to := i + (0.1 if i == 0 and r < 3 else right[i])
		m.block(_skin, Vector4(from + 0.015 + Plan.SIDES, to - 0.015 + Plan.SIDES, y.x, y.y), Vector2(lift, lift), 0.4,
			TONES[tone % 4])
	for i in Plan.SIDES:
		if between and i != 0:
			var next := (i + 1) % Plan.SIDES
			tone += dice.randi_range(1, 2)
			var lift := dice.randf_range(0.45, 0.8)
			m.block(_skin, Vector4(i + right[i] + 0.015, i + 1 - left[next] - 0.015, y.x, y.y), Vector2(lift, lift), 0.4,
				TONES[tone % 4])
	return tone


## A wooden deck on brackets around the tower, with a low rail.
static func balcony(m: Mesher) -> void:
	m.part = Plan.TOWER
	for s in Plan.SIDES:
		_deck(m, s)
		_rail(m, s)
		_post(m, s)


## A point of a side at u around, height y, half_width out.
static func _at(u: float, y: float, half_width: float) -> Vector3:
	return Plan.on_sides(u, y, half_width)


static func _deck(m: Mesher, s: int) -> void:
	var wood := Plan.TIMBER
	var a := float(s)
	var b := s + 0.9999
	var heart := Vector3(0, 16.2, 0)
	m.quad([_at(a, 15.4, 9.0), _at(b, 15.4, 9.0), _at(b, 15.4, 11.5), _at(a, 15.4, 11.5)], heart, wood.darkened(0.25))
	m.accent = 1.0
	m.quad([_at(a, 15.4, 11.5), _at(b, 15.4, 11.5), _at(b, 16.7, 11.5), _at(a, 16.7, 11.5)], heart, wood)
	m.accent = 1.18
	m.quad([_at(a, 16.7, 11.5), _at(b, 16.7, 11.5), _at(b, 17.0, 11.2), _at(a, 17.0, 11.2)], heart, wood.lightened(0.16))
	m.accent = 0.0
	m.quad([_at(a, 17.0, 11.2), _at(b, 17.0, 11.2), _at(b, 17.0, 8.2), _at(a, 17.0, 8.2)], heart,
		Plan.HONEY.darkened(0.12))


## The rail: its outside, top and inside.
static func _rail(m: Mesher, s: int) -> void:
	var wood := Plan.TIMBER
	var a := float(s)
	var b := s + 0.9999
	var heart := _at(s + 0.5, 19.9, 10.7)
	m.quad([_at(a, 19.4, 11.1), _at(b, 19.4, 11.1), _at(b, 20.3, 11.1), _at(a, 20.3, 11.1)], heart, wood)
	m.quad([_at(a, 20.3, 11.1), _at(b, 20.3, 11.1), _at(b, 20.3, 10.3), _at(a, 20.3, 10.3)], heart, wood.lightened(0.16))
	m.quad([_at(a, 19.4, 10.3), _at(b, 19.4, 10.3), _at(b, 20.3, 10.3), _at(a, 20.3, 10.3)], heart, wood)


## A thick post at the corner and a bracket under it.
static func _post(m: Mesher, s: int) -> void:
	var wood := Plan.TIMBER
	var turn := Basis(Vector3.UP, (s - 0.5) * TAU / Plan.SIDES)
	m.place = Transform3D(turn, turn * Vector3(0, 0, 11.6))
	m.back_face = true
	m.bar(Vector2(0, 17.0), Vector2(0, 20.9), 1.3, Vector3(-0.8, 0.5, 0.0), wood.lightened(0.05))
	m.back_face = false
	m.place = Transform3D(turn * Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO)
	m.prism([Vector2(9.6, 11.6), Vector2(10.5, 11.8), Vector2(12.0, 14.6), Vector2(12.0, 15.4), Vector2(9.6, 15.4)],
		Vector3(-0.65, 0.65, 0.0), wood.darkened(0.06), false, true)
	m.place = Transform3D.IDENTITY
