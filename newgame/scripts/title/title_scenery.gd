## What stands around the title's towers, in one mesh: two rows of hills with trees, a row of small houses, the towers'
## lawn with its trees and painted shades, a grass bank down to the rally road, and flowers and bushes. Behind it the sky
## as a mesh and the clouds as one that drifts. Nothing casts a shadow.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Plants := preload("res://scripts/town/town_plants.gd")
const HouseSky := preload("res://scripts/house/house_sky.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Batch := preload("res://scripts/title/title_batch.gd")
const TitleCars := preload("res://scripts/title/title_cars.gd")

## The road lies this far under the towers' ground, so that the cars pass under the prizes.
const ROAD_DROP := 2.5
## The lower ground lies a little under the road.
const LOW_Y := -ROAD_DROP - 0.05
## Where the towers' lawn breaks off into the bank, which ends at the road's far edge.
const BANK_TOP_Z := 3.6
## Half the width of the ground, past every picture, and its far and near edges.
const HALF := 110.0
const BACK_Z := -60.0
const FRONT_Z := 95.0
const HILL_DETAIL := Vector2i(12, 3)
const FAR_EACH_SIDE := 4
const NEAR_EACH_SIDE := 5
const HILL_TREE_PALE := 0.1
## The small houses behind: depth, how far apart and how many each side, how large, and how pale.
const ROW_Z := -22.0
const ROW_APART := 11.0
const ROW_EACH_SIDE := 4
const ROW_SCALE := 1.45
const PALE := 0.16
const ROOFS: Array[Color] = [Color("#c96a5b"), Color("#d9a441"), Color("#7fa7b8"), Color("#a98bb8")]
const WALL := Color("#fdf0d8")
const PANE := Color("#7cc8f8")
## The trees beside and behind the towers, as x, z and size.
const TREES: Array[Vector3] = [Vector3(-27, -3, 1.4), Vector3(-19.5, -4.5, 1.45), Vector3(-8, -6, 1.0),
	Vector3(8, -5.5, 1.0), Vector3(19.5, -4, 1.45), Vector3(26.5, -7, 1.2)]
const CLOUD_Z := -42.0
const CLOUDS: Array[Vector3] = [Vector3(-32, 17, 1.0), Vector3(-9, 23, 0.8), Vector3(24, 15, 1.15),
	Vector3(46, 26, 0.9), Vector3(-44, 34, 1.3), Vector3(10, 36, 1.2)]
const PUFFS: Array[Vector3] = [Vector3(0, 0, 2.3), Vector3(2.4, -0.3, 1.7), Vector3(-2.4, -0.4, 1.6),
	Vector3(0.9, 1.0, 1.7)]
const SKY_Z := -80.0
const SKY_HALF := 260.0
const SKY_ROWS: Array[Vector2] = [Vector2(-90, 0), Vector2(0, 0), Vector2(42, 1), Vector2(170, 1)]
const PETALS := 5


## The pieces in the order they are built: each step puts its own into the batch, the last three into `parent` as
## "Land", "Sky" and "Clouds". `towers_x` are where painted shade lies under the towers.
static func steps(parent: Node3D, kit: Kit, towers_x: PackedFloat32Array) -> Array[Step]:
	var land := Batch.new()
	var out: Array[Step] = [Step.new("ground", _ground.bind(kit, land))]
	for side: int in [-1, 1]:
		out.append(Step.new("far hills", _far_hills.bind(kit, land, side)))
		out.append(Step.new("near hills", _near_hills.bind(kit, land, side)))
		out.append(Step.new("row", _row.bind(kit, land, side)))
	out.append(Step.new("trees", _trees.bind(kit, land, towers_x)))
	out.append(Step.new("garden", _garden.bind(kit, land)))
	out.append(Step.new("land", func() -> void: _add(parent, "Land", land.mesh(kit.material))))
	var flat := HouseSky.unshaded(kit, false)
	out.append(Step.new("sky", func() -> void: _add(parent, "Sky", _sky(flat))))
	out.append(Step.new("clouds", func() -> void: _add(parent, "Clouds", _clouds(flat))))
	return out


static func _add(parent: Node3D, node_name: String, mesh: ArrayMesh) -> void:
	var out := MeshInstance3D.new()
	out.name = node_name
	out.mesh = mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)


## The town's lawn colors look faded from far: more color, a little less light.
static func _richer(color: Color) -> Color:
	return Color.from_hsv(color.h, minf(color.s * HouseSky.RICHER, 1.0), color.v * HouseSky.DIMMED)


static func _ground(kit: Kit, land: Batch) -> void:
	var m := Models.Mesher.new()
	var grass := _richer(Kit.GRASS)
	var far_edge := TitleCars.ROAD.x - 0.1
	m.quad([Vector3(-HALF, 0, BACK_Z), Vector3(HALF, 0, BACK_Z), Vector3(HALF, 0, BANK_TOP_Z),
		Vector3(-HALF, 0, BANK_TOP_Z)], grass)
	# The bank darker toward its foot, and a bright lip where the lawn breaks off, so that it reads as a slope.
	var half_way := Vector2(LOW_Y * 0.55, lerpf(BANK_TOP_Z, far_edge, 0.55))
	m.quad([Vector3(-HALF, 0, BANK_TOP_Z), Vector3(HALF, 0, BANK_TOP_Z), Vector3(HALF, half_way.x, half_way.y),
		Vector3(-HALF, half_way.x, half_way.y)], grass.darkened(0.08))
	m.quad([Vector3(-HALF, half_way.x, half_way.y), Vector3(HALF, half_way.x, half_way.y),
		Vector3(HALF, LOW_Y, far_edge), Vector3(-HALF, LOW_Y, far_edge)], grass.darkened(0.2))
	m.quad([Vector3(-HALF, 0.03, BANK_TOP_Z - 0.55), Vector3(HALF, 0.03, BANK_TOP_Z - 0.55),
		Vector3(HALF, 0.03, BANK_TOP_Z + 0.05), Vector3(-HALF, 0.03, BANK_TOP_Z + 0.05)], grass.lightened(0.3))
	m.quad([Vector3(-HALF, LOW_Y, far_edge), Vector3(HALF, LOW_Y, far_edge), Vector3(HALF, LOW_Y, FRONT_Z),
		Vector3(-HALF, LOW_Y, FRONT_Z)], grass)
	land.add(m.mesh(kit.material))


static func _far_hills(kit: Kit, land: Batch, side: int) -> void:
	var m := Models.Mesher.new()
	for i in range(0 if side > 0 else 1, FAR_EACH_SIDE + 1):
		var x := i * side * 19.0 - 8.0
		m.ball(Vector3(x, -1.0, -56.0), Vector3(16.0, 10.5 + posmod(i * side * 5, 4), 7.0), HouseSky.FAR_HILL,
			HILL_DETAIL, PI * 0.55)
	land.add(m.mesh(kit.material))


static func _near_hills(kit: Kit, land: Batch, side: int) -> void:
	var m := Models.Mesher.new()
	var tree := _pale(Plants.far_tree(kit), kit.material, HILL_TREE_PALE)
	for k in range(0 if side > 0 else 1, NEAR_EACH_SIDE + 1):
		var i := k * side
		var at := Vector3(i * 12.5 - 4.0 + posmod(i, 3), -1.0, -34.0 - posmod(i, 2) * 3.0)
		var radii := Vector3(10.0, 5.5 + posmod(i * 3, 4) * 0.7, 5.0)
		m.ball(at, radii, HouseSky.NEAR_HILLS[posmod(i, 2)], HILL_DETAIL, PI * 0.55)
		if posmod(i, 2) == 0:
			# A tree on the dome, near its top.
			var up := radii.y * 0.82
			land.add(tree, Transform3D(Basis.from_scale(Vector3.ONE * 1.15), at + Vector3(2.6, up, 2.2)))
	land.add(m.mesh(kit.material))


static func _row(kit: Kit, land: Batch, side: int) -> void:
	var houses: Array[ArrayMesh] = []
	for roof in ROOFS:
		houses.append(_pale(_house(kit, roof), kit.material, PALE))
	var tree := _pale(Plants.far_tree(kit), kit.material, PALE)
	var size := Basis.from_scale(Vector3.ONE * ROW_SCALE)
	for k in range(0 if side > 0 else 1, ROW_EACH_SIDE + 1):
		var i := k * side
		var x := i * ROW_APART - 4.0
		land.add(houses[posmod(i, houses.size())], Transform3D(size, Vector3(x, 0, ROW_Z - posmod(i, 2))))
		land.add(tree, Transform3D(size, Vector3(x + ROW_APART * 0.5, 0, ROW_Z - 2.0 + posmod(i, 3))))


# A small house with its gable to the front: walls, roof, chimney, a door and two windows.
static func _house(kit: Kit, roof: Color) -> ArrayMesh:
	var m := Models.Mesher.new()
	m.box(Vector3(0, 1.0, 0), Vector3(2.8, 2.0, 2.6), WALL)
	m.flat(Vector3(-1.4, 2.0, 1.3), Vector3(1.4, 2.0, 1.3), Vector3(0, 3.4, 1.3), WALL, Vector3.BACK)
	for side: float in [-1.0, 1.0]:
		var lean := Basis(Vector3.BACK, -side * PI / 4.0)
		m.box(Vector3(side * 0.86, 2.62, 0), Vector3(2.5, 0.24, 3.2), roof if side < 0.0 else roof.darkened(0.08), lean)
		var at := Vector3(side * 0.85, 1.15, 1.33)
		_pane(m, at, Vector2(0.72, 0.76), Kit.WHITE)
		_pane(m, at + Vector3(0, 0, 0.02), Vector2(0.52, 0.56), PANE)
	_pane(m, Vector3(0, 0.72, 1.33), Vector2(0.72, 1.44), Kit.WOOD)
	m.box(Vector3(0.75, 3.3, -0.4), Vector3(0.5, 1.1, 0.5), roof.darkened(0.2))
	m.disc(Vector3(0.6, 0.03, 0.2), Vector2(2.2, 1.9), Plants.shaded(Kit.GRASS), 8)
	return m.mesh(kit.material)


static func _pane(m: Models.Mesher, at: Vector3, size: Vector2, color: Color) -> void:
	var half := Vector3(size.x, size.y, 0) * 0.5
	m.quad([at - half, at + Vector3(half.x, -half.y, 0), at + half, at + Vector3(-half.x, half.y, 0)], color, Vector3.BACK)


static func _trees(kit: Kit, land: Batch, towers_x: PackedFloat32Array) -> void:
	var near := Plants.tree(kit)
	var far := Plants.far_tree(kit)
	for each in TREES:
		# The full tree only for the two big ones at the sides of the street.
		var tree := near if each.z > 1.4 else far
		land.add(tree,Transform3D(Basis.from_scale(Vector3.ONE * each.z), Vector3(each.x, 0, each.y)))
	var shade := Plants.shade(kit, 2.9, 3.0, _richer(Kit.GRASS))
	for x in towers_x:
		land.add(shade, Transform3D(Basis.IDENTITY, Vector3(x, 0.04, 0)))


# Flower beds on the lawn's lip, on the bank and before the road; bushes among them.
static func _garden(kit: Kit, land: Batch) -> void:
	var m := Models.Mesher.new()
	var bush := Plants.bush(kit)
	# Between the towers, on the lawn.
	for i in 5:
		_bed(m, Vector3(-16.0 + i * 8.0, 0.0, 2.5), i)
	for i in 28:
		var x := -34.0 + i * 2.6
		var along := fposmod(i * 0.37, 1.0)
		var z := lerpf(BANK_TOP_Z + 0.4, TitleCars.ROAD.x - 1.2, along)
		_bed(m, Vector3(x + 0.7, lerpf(0.0, LOW_Y, (z - BANK_TOP_Z) / (TitleCars.ROAD.x - 0.1 - BANK_TOP_Z)) + 0.05, z), i + 1)
	for i in 22:
		var x := -32.0 + i * 3.05
		var at := Vector3(x, LOW_Y, TitleCars.ROAD.y + 1.6 + fposmod(i * 1.7, 3.2))
		if i % 5 == 3:
			land.add(bush, Transform3D(Basis.from_scale(Vector3.ONE * 0.95), at))
		else:
			_bed(m, at, i)
	land.add(m.mesh(kit.material))


# Three flowers with their leaves, open toward the camera: a few flat triangles each.
static func _bed(m: Models.Mesher, at: Vector3, kind: int) -> void:
	var lean := Basis(Vector3.RIGHT, PI * 0.32)
	for k in 3:
		var foot := at + Vector3((k - 1) * 0.55, 0, 0.2 if k == 1 else -0.1)
		var head := foot + Vector3(0, 0.42 if k == 1 else 0.3, 0)
		for side: float in [-1.0, 1.0]:
			m.flat(foot, foot + Vector3(side * 0.42, 0.14, 0.06), foot + Vector3(side * 0.1, 0.24, 0.06),
				Kit.LEAVES, Vector3(0, 0.6, 1))
		var bloom := Plants.BLOOMS[posmod(kind + k, Plants.BLOOMS.size())]
		for p in PETALS:
			var a := TAU * p / PETALS
			m.flat(head, head + lean * Vector3(cos(a - 0.55), 0, sin(a - 0.55)) * 0.3,
				head + lean * Vector3(cos(a + 0.55), 0, sin(a + 0.55)) * 0.3, bloom, lean.y)
		var heart := head + lean.y * 0.03
		for p in 3:
			var a := TAU * p / 3.0
			var b := TAU * (p + 1) / 3.0
			m.flat(heart, heart + lean * Vector3(cos(a), 0, sin(a)) * 0.13, heart + lean * Vector3(cos(b), 0, sin(b)) * 0.13,
				Plants.BLOOM_HEART, lean.y)


static func _pale(mesh: ArrayMesh, material: Material, share: float) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in colors.size():
		colors[i] = colors[i].lerp(HouseSky.SKY_LOW, share)
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, material)
	return out


# The wall of sky, pale low down and blue above.
static func _sky(material: Material) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for i in SKY_ROWS.size() - 1:
		# Two triangles, clockwise as seen from the front.
		for corner: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1),
				Vector2(1, 1)]:
			var row := SKY_ROWS[i + int(corner.y)]
			points.append(Vector3(corner.x * SKY_HALF, row.x, SKY_Z))
			normals.append(Vector3.BACK)
			colors.append(HouseSky.SKY_LOW.lerp(HouseSky.SKY, row.y))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, material)
	return out


static func _clouds(material: Material) -> ArrayMesh:
	var m := Models.Mesher.new()
	for cloud in CLOUDS:
		for i in PUFFS.size():
			var puff := PUFFS[i]
			var radius := puff.z * cloud.z
			m.ball(Vector3(cloud.x + puff.x * cloud.z, cloud.y + puff.y * cloud.z, CLOUD_Z + i * 0.1),
				Vector3(radius, radius * 0.72, radius * 0.6), Color.WHITE, Vector2i(9, 4))
	return m.mesh(material)
