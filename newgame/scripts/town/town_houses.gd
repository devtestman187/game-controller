## A small house with its gable to the front, as a mesh: eaves, a chimney, a door with a step, two windows with
## flower boxes, a round window under the roof and its painted shade.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Plants := preload("res://scripts/town/town_plants.gd")

const ROOFS: Array[Color] = [Color("#c96a5b"), Color("#d9a441"), Color("#7fa7b8"), Color("#a98bb8")]
const WALL := Color("#fdf0d8")
const PANE := Color("#7cc8f8")
const CHIMNEY := Color("#c9836a")
const KNOB := Color("#ffd23f")
const STONE := Color("#d8d0c0")


static func mesh(kit: Kit, roof: Color) -> ArrayMesh:
	var m := Models.Mesher.new()
	_shade(m)
	_walls(m)
	_roof(m, roof)
	_door(m)
	for side: float in [-1.0, 1.0]:
		_window(m, Vector3(side * 0.88, 1.15, 1.32), Plants.BLOOMS[0 if side < 0.0 else 1])
	return m.mesh(kit.material)


static func _shade(m: Models.Mesher) -> void:
	var color := Plants.shaded(Kit.GRASS)
	var foot: Array[Vector3] = [Vector3(-1.5, 0.03, 1.4), Vector3(1.6, 0.03, 1.4), Vector3(2.7, 0.03, -0.6),
		Vector3(2.6, 0.03, -2.6), Vector3(-0.4, 0.03, -2.6), Vector3(-1.5, 0.03, -1.0)]
	for i in range(1, foot.size() - 1):
		m.flat(foot[0], foot[i], foot[i + 1], color, Vector3.UP)


static func _walls(m: Models.Mesher) -> void:
	m.box(Vector3(0, 1.0, 0), Vector3(2.8, 2.0, 2.6), WALL)
	m.box(Vector3(0, 0.12, 0), Vector3(2.92, 0.24, 2.72), STONE)
	for face: float in [1.0, -1.0]:
		m.flat(Vector3(-1.4, 2.0, 1.3 * face), Vector3(1.4, 2.0, 1.3 * face), Vector3(0, 3.4, 1.3 * face), WALL,
			Vector3(0, 0, face))
	# The round window: a white ring and a pane before it.
	var lie := Basis(Vector3.RIGHT, PI / 2.0)
	m.cylinder(Vector3(0, 2.48, 1.31), Vector3(0.3, 0.3, 0.06), Kit.WHITE, 8, lie)
	m.cylinder(Vector3(0, 2.48, 1.34), Vector3(0.2, 0.2, 0.06), PANE, 8, lie)


static func _roof(m: Models.Mesher, roof: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var lean := Basis(Vector3.BACK, -side * PI / 4.0)
		m.box(Vector3(side * 0.86, 2.62, 0), Vector3(2.5, 0.24, 3.2), roof if side < 0.0 else roof.darkened(0.08), lean)
	m.box(Vector3(0, 3.5, 0), Vector3(0.3, 0.2, 3.26), roof.darkened(0.2))
	m.box(Vector3(0.75, 3.3, -0.4), Vector3(0.5, 1.1, 0.5), CHIMNEY)
	m.box(Vector3(0.75, 3.9, -0.4), Vector3(0.62, 0.14, 0.62), CHIMNEY.darkened(0.2))


static func _door(m: Models.Mesher) -> void:
	m.box(Vector3(0, 0.74, 1.31), Vector3(0.88, 1.52, 0.08), Kit.WHITE)
	m.box(Vector3(0, 0.7, 1.33), Vector3(0.72, 1.4, 0.12), Kit.WOOD)
	m.box(Vector3(0, 0.08, 1.55), Vector3(1.1, 0.16, 0.45), STONE)
	m.ball(Vector3(0.2, 0.68, 1.42), Vector3.ONE * 0.08, KNOB, Vector2i(6, 3))


static func _window(m: Models.Mesher, at: Vector3, bloom: Color) -> void:
	m.box(at, Vector3(0.68, 0.72, 0.08), Kit.WHITE)
	m.box(at + Vector3(0, 0, 0.04), Vector3(0.5, 0.54, 0.08), PANE)
	m.box(at + Vector3(0, 0, 0.09), Vector3(0.06, 0.54, 0.02), Kit.WHITE)
	m.box(at + Vector3(0, -0.46, 0.08), Vector3(0.74, 0.18, 0.2), Kit.WOOD)
	for k in 3:
		m.ball(at + Vector3((k - 1) * 0.22, -0.32, 0.1), Vector3(0.11, 0.1, 0.1), bloom, Vector2i(5, 3))
