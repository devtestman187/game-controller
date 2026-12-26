## What stands around a phone's one trophy house: a sky with a few clouds, a lawn with a path, two rows of hills with
## trees, and flowers. It is the big screen's colors (house_sky.gd, none near a player's) at a fraction of its
## triangles, as a phone's whole picture has few to spend. Built a piece a picture; nothing in it casts a shadow.
extends RefCounted

const Surround := preload("res://scripts/house/house_sky.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const TownMesh := preload("res://scripts/town/town_mesh.gd")
const Step := preload("res://scripts/town/town_step.gd")

## The sky is a wall far behind, wider and taller than any picture: half width, z and the heights of its colors. It
## is far, so that the lawn still reaches the horizon when the camera is high up a tall house.
const SKY_HALF := 220.0
const SKY_Z := -200.0
const SKY_ROWS: Array[Vector2] = [Vector2(-60, 0), Vector2(6, 0), Vector2(28, 1), Vector2(120, 1)]
const LAWN := Color("#8ccc70")
const LAWN_HALF := 220.0
const LAWN_BACK := -199.0
const LAWN_FRONT := 80.0
## The clouds' height over the camera and their depth: they go up with the camera, so that they stay in the picture.
const CLOUD_Z := -42.0
const CLOUD_OVER := 3.0
## Clouds as x, height over CLOUD_OVER, size.
const CLOUDS: Array[Vector3] = [Vector3(-26, 2, 1.1), Vector3(-10, 5, 0.8), Vector3(8, 1, 1.0), Vector3(25, 4, 1.2),
	Vector3(40, 1, 0.9)]
## A cloud's puffs as x, y and radius.
const PUFFS: Array[Vector3] = [Vector3(0, 0, 2.2), Vector3(2.3, -0.3, 1.6), Vector3(-2.3, -0.4, 1.5),
	Vector3(0.8, 0.9, 1.6)]
## Hills as x, z, width radius; far ones are taller and pale.
const FAR_HILLS: Array[Vector3] = [Vector3(-52, -48, 20), Vector3(-14, -50, 24), Vector3(28, -47, 22),
	Vector3(62, -50, 20)]
const NEAR_HILLS: Array[Vector3] = [Vector3(-40, -30, 15), Vector3(-15, -34, 13), Vector3(13, -31, 16),
	Vector3(38, -33, 13)]
## A ridge at the horizon, so that the lawn's far edge is no bare line when the camera is high.
const DISTANT_HILLS: Array[Vector3] = [Vector3(-120, -180, 50), Vector3(-45, -185, 55), Vector3(35, -180, 48),
	Vector3(105, -185, 55)]
const DISTANT_HIGH := 18.0
const DISTANT := Color("#b5dfc0")
const FAR_HIGH := 14.0
const NEAR_HIGH := 7.0
## Round trees on the near hills and bushes on the lawn, as x, z, size.
const TREES: Array[Vector3] = [Vector3(-31, -24, 1.2), Vector3(-20, -26, 0.9), Vector3(-9, -23, 1.1),
	Vector3(11, -24, 1.0), Vector3(20, -26, 1.3), Vector3(32, -23, 0.9)]
const BUSHES: Array[Vector3] = [Vector3(-7.5, -3, 1.0), Vector3(-10, 1, 0.8), Vector3(7, -4, 1.2),
	Vector3(10.5, -1, 0.8)]
const TRUNK := Color("#9a6a3a")
const LEAVES := Color("#5fa857")
## White, yellow and cream only: no flower has a player's color.
const PETALS: Array[Color] = [Color("#ffffff"), Color("#ffe566"), Color("#fff1d6")]
const FLOWERS := 30
## The path from the house's step toward the camera.
const PATH := Color("#e9e2d2")
const PATH_HALF := 1.3
const PATH_FROM := 1.7
const PATH_TO := 30.0


## Adds "Backdrop" to `parent` in small steps; only the last one puts anything there.
static func steps(parent: Node3D, kit: Kit) -> Array[Step]:
	var made: Dictionary[String, Mesh] = {}
	# The hills and the clouds take two pieces each, so that no piece holds up a picture for long.
	var hills := Models.Mesher.new()
	var clouds := Models.Mesher.new()
	var half := CLOUDS.size() / 2
	return [
		Step.new("far hills", func() -> void: _far_hills(hills)),
		Step.new("near hills", func() -> void: made["hills"] = _near_hills(hills, kit)),
		Step.new("garden", func() -> void: made["garden"] = _garden(kit)),
		Step.new("clouds", func() -> void: _add_clouds(clouds, 0, half)),
		Step.new("more clouds", func() -> void:
			_add_clouds(clouds, half, CLOUDS.size())
			made["clouds"] = clouds.mesh(_unshaded())),
		Step.new("sky", func() -> void: made["sky"] = _sky()),
		Step.new("backdrop", func() -> void: _stand(parent, made), true),
	]


## Lifts the clouds with the camera at `high`.
static func follow(backdrop: Node3D, high: float) -> void:
	(backdrop.get_node("Clouds") as Node3D).position.y = high + CLOUD_OVER


static func _stand(parent: Node3D, made: Dictionary[String, Mesh]) -> void:
	var out := Node3D.new()
	out.name = "Backdrop"
	parent.add_child(out)
	TownMesh.node(out, "Sky", made["sky"])
	TownMesh.node(out, "Clouds", made["clouds"])
	TownMesh.node(out, "Hills", made["hills"])
	TownMesh.node(out, "Garden", made["garden"])


static func _far_hills(m: Models.Mesher) -> void:
	for hill in DISTANT_HILLS:
		m.ball(Vector3(hill.x, 0, hill.y), Vector3(hill.z, DISTANT_HIGH, 8), DISTANT, Vector2i(14, 5), PI * 0.55)
	for hill in FAR_HILLS:
		m.ball(Vector3(hill.x, 0, hill.y), Vector3(hill.z, FAR_HIGH, 6), Surround.FAR_HILL, Vector2i(14, 5), PI * 0.55)


# The near hills and their trees, and the mesh of all the hills.
static func _near_hills(m: Models.Mesher, kit: Kit) -> ArrayMesh:
	for i in NEAR_HILLS.size():
		var hill := NEAR_HILLS[i]
		m.ball(Vector3(hill.x, 0, hill.y), Vector3(hill.z, NEAR_HIGH, 5), Surround.NEAR_HILLS[i % 2], Vector2i(14, 5),
			PI * 0.55)
	for tree in TREES:
		var size := tree.z
		m.cylinder(Vector3(tree.x, 3.0 + size, tree.y), Vector3(0.35, 0.3, 2.5) * size, TRUNK, 6)
		m.ball(Vector3(tree.x, 5.5 + size, tree.y), Vector3.ONE * 1.8 * size, LEAVES, Vector2i(8, 5))
	return m.mesh(kit.material)


# The lawn, the path, bushes and flowers.
static func _garden(kit: Kit) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.quad([Vector3(-LAWN_HALF, -0.03, LAWN_BACK), Vector3(LAWN_HALF, -0.03, LAWN_BACK),
		Vector3(LAWN_HALF, -0.03, LAWN_FRONT), Vector3(-LAWN_HALF, -0.03, LAWN_FRONT)], LAWN)
	m.quad([Vector3(-PATH_HALF, 0.0, PATH_FROM), Vector3(PATH_HALF, 0.0, PATH_FROM),
		Vector3(PATH_HALF, 0.0, PATH_TO), Vector3(-PATH_HALF, 0.0, PATH_TO)], PATH)
	for bush in BUSHES:
		m.ball(Vector3(bush.x, 0.4 * bush.z, bush.y), Vector3(1.3, 0.9, 1.0) * bush.z, LEAVES, Vector2i(8, 5))
	for i in FLOWERS:
		# A fixed scatter: left and right of the house, never on the path.
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * (2.8 + fposmod(i * 2.7, 7.0)), 0.18, fposmod(i * 3.9, 12.0) - 3.0)
		m.ball(at, Vector3.ONE * 0.2, PETALS[i % PETALS.size()], Vector2i(6, 3))
	return m.mesh(kit.material)


static func _add_clouds(m: Models.Mesher, from: int, to: int) -> void:
	for i in range(from, to):
		var cloud := CLOUDS[i]
		for puff in PUFFS:
			var radius := puff.z * cloud.z
			m.ball(Vector3(cloud.x + puff.x * cloud.z, cloud.y + puff.y * cloud.z, CLOUD_Z),
				Vector3(radius, radius * 0.72, radius * 0.6), Color.WHITE, Vector2i(8, 5))


# The wall of sky, pale low down and blue above.
static func _sky() -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for i in SKY_ROWS.size() - 1:
		var low := SKY_ROWS[i]
		var high := SKY_ROWS[i + 1]
		# Two triangles, clockwise as seen from the front.
		for corner: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1),
				Vector2(1, 1)]:
			var row := high if corner.y > 0.0 else low
			points.append(Vector3(corner.x * SKY_HALF, row.x, SKY_Z))
			colors.append(Surround.SKY_LOW.lerp(Surround.SKY, row.y))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, _unshaded())
	return out


static func _unshaded() -> StandardMaterial3D:
	var out := Kit.new().material
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return out
