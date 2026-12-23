## The tower's upper half: sand-colored walls between dark beams, with lit windows.
extends RefCounted

const Plan := preload("res://scripts/shape/models/windmill_plan.gd")
const Mesher := preload("res://scripts/shape/models/block_mesher.gd")

const PLASTER := Color("#E6D5AC")


static func _skin(u: float, y: float, lift: float) -> Vector3:
	return Plan.on_sides(u, y, remap(y, Plan.STONE_TOP, Plan.WALL_TOP, 8.6, 8.1) + lift)


static func upper_walls(m: Mesher) -> void:
	m.part = Plan.TOWER
	Plan.band(m, _skin, Vector2(16.9, Plan.WALL_TOP), PLASTER)
	for s in Plan.SIDES:
		_side(m, s)
	# Two windows low in the stone, one at each side toward the back.
	for s: int in [3, 5]:
		m.place = Transform3D(Basis(Vector3.UP, s * TAU / Plan.SIDES), Vector3.ZERO) \
			* Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0, 0, 11.75))
		_window(m, Vector2(0, 8.6), Vector2(3.4, 4.6), false)
	m.place = Transform3D.IDENTITY


static func _side(m: Mesher, s: int) -> void:
	var top := Plan.WALL_TOP
	m.place = Transform3D.IDENTITY
	m.tri([Plan.on_sides(s, top, 8.1), Plan.on_sides(s + 0.9999, top, 8.1), Vector3(0, top, 0)], Vector3.ZERO,
		Plan.TIMBER)
	m.closed_top = false
	m.block(_skin, Vector4(s + 0.87, s + 1.13, 17.0, 27.4), Vector2(0.55, 0.55), 0.18, Plan.TIMBER)
	m.closed_top = true
	var turn := Basis(Vector3.UP, s * TAU / Plan.SIDES)
	m.place = Transform3D(turn, turn * Vector3(0, 0, 8.3))
	m.bar(Vector2(-2.7, 26.4), Vector2(2.7, 26.4), 1.5, Vector3(0.0, 0.75, 0.15), Plan.TIMBER)
	# No window at the front (side 0): the sail that hangs there hides it. The shutters are on the windows beside it, so
	# that a trophy still shows them.
	match s:
		1, 4, 7:
			_window(m, Vector2(0, 21.4), Vector2(3.3, 4.9), true)
		_:
			m.bar(Vector2(-2.4, 17.6), Vector2(2.4, 25.6), 1.05, Vector3(0.0, 0.5, 0.15), Plan.TIMBER)


static func _window(m: Mesher, at: Vector2, size: Vector2, shutters: bool) -> void:
	var half := size * 0.5
	m.glow = 1.0
	m.prism([at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)], Vector3(0.3, 0.35, 0.0),
		Plan.WARM)
	m.glow = 0.0
	var wood := Plan.TIMBER.lightened(0.08)
	for side: float in [-1.0, 1.0]:
		m.bar(at + Vector2(half.x * side, -half.y - 0.4), at + Vector2(half.x * side, half.y + 0.4), 0.8,
			Vector3(0, 1.0, 0.15), wood)
		m.bar(at + Vector2(-half.x + 0.4, half.y * side), at + Vector2(half.x - 0.4, half.y * side), 0.8,
			Vector3(0, 0.95, 0.0), wood)
	m.bar(at - Vector2(0, half.y - 0.4), at + Vector2(0, half.y - 0.4), 0.45, Vector3(0.3, 0.7, 0.0), wood)
	m.bar(at - Vector2(half.x - 0.4, 0), at + Vector2(half.x - 0.4, 0), 0.45, Vector3(0.3, 0.7, 0.0), wood)
	if shutters:
		m.accent = 1.0
		for side: float in [-1.0, 1.0]:
			var x := at.x + side * (half.x + 1.25)
			m.bar(Vector2(x, at.y - half.y - 0.3), Vector2(x, at.y + half.y + 0.3), 1.6, Vector3(0, 1.05, 0.25), Plan.BLUE)
		m.accent = 0.0
