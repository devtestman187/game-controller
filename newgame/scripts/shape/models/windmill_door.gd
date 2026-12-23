## The door: planks with iron bands in an arch of single stones, and the step before it.
extends RefCounted

const Plan := preload("res://scripts/shape/models/windmill_plan.gd")
const Mesher := preload("res://scripts/shape/models/block_mesher.gd")

## Where the arch begins to bend, and half the door's width.
const SPRING := 8.0
const INNER := 4.6
const OUTER := 6.5
## Depth of the arch's stones: (back z, front z, chamfer).
const STONE := Vector3(9.0, 13.6, 0.35)
const TONES: Array[Color] = [Color("#EDE0C0"), Color("#E0D0AA"), Color("#F4EAD0")]


static func door(m: Mesher) -> void:
	m.part = Plan.DOOR
	m.place = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-8.0)), Vector3.ZERO)
	_planks(m)
	_jambs(m)
	_arch(m)
	m.place = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
	m.prism([Vector2(-6.4, -11), Vector2(-6.4, -14.6), Vector2(-5.4, -15.4), Vector2(5.4, -15.4), Vector2(6.4, -14.6),
		Vector2(6.4, -11)], Vector3(0.3, 1.4, 0.35), Plan.SAND.lightened(0.4))
	m.place = Transform3D.IDENTITY


static func _planks(m: Mesher) -> void:
	for i in 4:
		var x0 := -INNER + i * INNER * 0.5
		var x1 := x0 + INNER * 0.5
		var line := PackedVector2Array([Vector2(x0 + 0.04, -0.8), Vector2(x1 - 0.04, -0.8)])
		for k in 4:
			var x := lerpf(x1 - 0.04, x0 + 0.04, k / 3.0)
			line.append(Vector2(x, SPRING + sqrt(maxf(INNER * INNER - x * x, 0.02))))
		m.accent = 1.0 if i % 2 == 0 else 1.12
		m.prism(line, Vector3(10.6, 12.5, 0.28), Plan.BLUE if i % 2 == 0 else Plan.BLUE.lightened(0.1))
	m.accent = 0.0
	for y: float in [2.7, 8.3]:
		m.bar(Vector2(-4.4, y), Vector2(3.4, y), 1.15, Vector3(12.4, 13.0, 0.2), Plan.IRON)
	m.prism(Mesher.ring_points(Vector2(2.9, 5.6), 0.95, 6), Vector3(12.4, 13.4, 0.3), Plan.YELLOW)


## Two stones up each side of the door.
static func _jambs(m: Mesher) -> void:
	for side: float in [-1.0, 1.0]:
		m.prism([Vector2(INNER * side, -1.4), Vector2((OUTER + 0.4) * side, -1.4), Vector2((OUTER + 0.3) * side, 3.8),
			Vector2(INNER * side, 3.8)], STONE, TONES[1 if side > 0.0 else 0])
		m.prism([Vector2(INNER * side, 3.95), Vector2(OUTER * side, 3.95), Vector2(OUTER * side, SPRING - 0.1),
			Vector2(INNER * side, SPRING - 0.1)], STONE - Vector3(0, 0.2, 0), TONES[2 if side > 0.0 else 1])


## Five stones around the top, the middle one a key.
static func _arch(m: Mesher) -> void:
	var at := Vector2(0, SPRING)
	for i in 5:
		var a := PI * i / 5.0 + 0.015
		var b := PI * (i + 1) / 5.0 - 0.015
		var middle := (a + b) * 0.5
		var key := 0.35 if i == 2 else 0.0
		m.prism([at + Vector2.from_angle(a) * INNER, at + Vector2.from_angle(a) * (OUTER + key),
			at + Vector2.from_angle(middle) * (OUTER + key + 0.02), at + Vector2.from_angle(b) * (OUTER + key),
			at + Vector2.from_angle(b) * INNER, at + Vector2.from_angle(middle) * (INNER + 0.05)],
			STONE + Vector3(0, key, 0), TONES[(i * 2) % 3])
