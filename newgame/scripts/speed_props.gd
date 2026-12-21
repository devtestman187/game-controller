## The speed scene's game pieces: the boost pads, the bolts and the rabbit.
extends RefCounted

const Track := preload("res://scripts/track.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")


## The pads are flat on the road, so they go into the standing mesh.
static func pads(m: Models.Mesher) -> void:
	for s: float in [Track.STRAIGHT_X + Track.ARC + 4.0, Track.LAP - Track.ARC - 4.0]:
		_pad(m, s)


static func bolts(kit: Kit, parent: Node) -> void:
	var placed: Array[Transform3D] = []
	for spot: Vector2 in [Vector2(26, -1.4), Vector2(29, -1.4), Vector2(36, 1.4), Vector2(39, 1.4), Vector2(56, -1.4),
			Vector2(59, 1.4), Vector2(90, -1.6), Vector2(93, -1.6), Vector2(100, 1.4), Vector2(103, 1.4),
			Vector2(123, -1.4), Vector2(126, 1.4)]:
		var road := Track.at(spot.x, spot.y)
		placed.append(Transform3D(Basis(Vector3.UP, spot.x), road.pos))
	kit.multi(_bolt_mesh(kit), "Bolts", placed, false, parent)


static func rabbit_mesh(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	# Faces +X or, turned round, -X; it crosses the road along Z looking at the viewer's side.
	m.ball(Vector3(0, 0.6, -0.15), Vector3(0.55, 0.55, 0.75), Kit.WHITE, Vector2i(10, 6))
	m.ball(Vector3(0, 1.3, 0.4), Vector3.ONE * 0.45, Kit.WHITE, Vector2i(10, 6))
	for x: float in [-0.2, 0.2]:
		m.ball(Vector3(x, 2.0, 0.3), Vector3(0.12, 0.5, 0.1), Kit.WHITE, Vector2i(8, 4))
		m.ball(Vector3(x * 0.9, 1.38, 0.82), Vector3.ONE * 0.07, Kit.INK, Vector2i(6, 3))
	m.ball(Vector3(0, 0.75, -0.9), Vector3.ONE * 0.24, Color("#f3efe6"), Vector2i(8, 4))
	return m.mesh(kit.material)


static func _pad(m: Models.Mesher, s: float) -> void:
	Kit.strip(m, s, s + 3.0, Vector3(-2.6, 0.2, 0.07), Color("#f08a24"))
	for k in 2:
		var from := s + 0.5 + k * 1.1
		for wing: float in [-2.1, -0.3]:
			m.quad([Kit.on_road(from + 0.9, -1.2, 0.09), Kit.on_road(from + 0.3, wing, 0.09),
				Kit.on_road(from, wing, 0.09), Kit.on_road(from + 0.5, -1.2, 0.09)], Kit.WHITE)


## A nut-like bolt standing on the road, with its shade.
static func _bolt_mesh(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.disc(Vector3(0.25, 0.07, 0.2), Vector2(0.55, 0.45), Kit.ROAD.darkened(0.22), 8)
	m.cylinder(Vector3(0, 0.3, 0), Vector3(0.55, 0.55, 0.35), Color("#ffd23f"), 6)
	m.cylinder(Vector3(0, 0.55, 0), Vector3(0.22, 0.18, 0.15), Kit.WHITE, 8)
	return m.mesh(kit.material)
