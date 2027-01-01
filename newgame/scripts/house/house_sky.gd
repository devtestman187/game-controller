## What stands around the trophy houses: the sky with its clouds, two rows of hills, a pale row of small houses with
## trees and bushes behind, the lawn and the street in front, and the big crown of a party's start with its light.
## It is the same for any number of houses, and nothing in it casts a shadow. The sky, the clouds and the light are
## unshaded and everything else wears the town's material, so no lamp is needed and both renderers show the same.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Ground := preload("res://scripts/town/town_ground.gd")
const Houses := preload("res://scripts/town/town_houses.gd")
const Plants := preload("res://scripts/town/town_plants.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const TownMesh := preload("res://scripts/town/town_mesh.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Step := preload("res://scripts/town/town_step.gd")

## Hills each side of the middle one, far and near; and how many hills or cloud puffs one step makes, so that no step
## stops the picture.
const FAR_EACH_SIDE := 7
const NEAR_EACH_SIDE := 10
const HILLS_A_STEP := 5
const PUFFS_A_STEP := 8
## No sky or hill color is near a player's color (test).
const SKY := Color("#8bd2fd")
const SKY_LOW := Color("#c8ebfd")
const FAR_HILL := Color("#9fd49c")
const NEAR_HILLS: Array[Color] = [Color("#74bd5e"), Color("#8ccc70")]
## The town's lawn and street are made for a near camera and look faded from here: this much more color and this much
## of their brightness.
const RICHER := 1.45
const DIMMED := 0.93
## A tree on every near hill, this far to the side of its top and toward the front, a little washed out.
const HILL_TREE_AT := Vector2(3.0, 2.0)
const HILL_TREE_PALE := 0.12
## The sky is a wall behind everything, wider and taller than any camera sees: its half width, then the heights
## where its color is set.
const SKY_Z := -80.0
const SKY_HALF := 220.0
const SKY_ROWS: Array[Vector2] = [Vector2(-80, 0), Vector2(0, 0), Vector2(45, 1), Vector2(150, 1)]
## The lawn's far edge, hidden inside the far hills, and its near edge and half width, past every picture.
const BACK_Z := -56.0
const FRONT_Z := 80.0
const HALF := 130.0
## Where the town's mown lawn and its street (laid out for the town's own places) come to lie under these houses.
const MOWN_Z := 2.5
const STREET_AT := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 2.2)), Vector3(0, 0, 1.6))
## The row behind: its depth, how far apart and how many each side of the middle, how large, and how far its colors
## are washed toward the sky so that it does not compete with the players' houses.
const ROW_Z := -22.0
const ROW_APART := 11.0
const ROW_EACH_SIDE := 7
const ROW_SCALE := 1.4
const PALE := 0.18
## A cloud: its puffs as x, y from its middle and radius; and the clouds as x, height and size. The lower ones are
## for near cameras, the higher ones for far ones.
const CLOUD_Z := -42.0
const PUFFS: Array[Vector3] = [Vector3(0, 0, 2.3), Vector3(2.4, -0.3, 1.7), Vector3(-2.4, -0.4, 1.6),
	Vector3(0.9, 1.0, 1.7)]
const CLOUDS: Array[Vector3] = [Vector3(-27, 15, 1.0), Vector3(-9, 20, 0.8), Vector3(22, 14, 1.1),
	Vector3(41, 22, 0.9), Vector3(-45, 33, 1.4), Vector3(13, 34, 1.2), Vector3(50, 37, 1.3), Vector3(-15, 45, 1.3)]
## The crown is this much larger than on a toy, and its foot this far over the toys' heads.
const CROWN_SCALE := 3.2
const CROWN_GAP := 0.3
## Down on a toy's head it is this share of that, and the head's top is this far over the toy's feet.
const CROWN_LOW_SIZE := 0.5
const HEAD_HIGH := Crown.HEAD_TOP
## What the start's camera holds over the houses, so that the crown is under the title plate.
const CROWN_OVER := 4.8
## The soft light behind the crown: its depth, radius and rays.
const LIGHT_Z := -3.5
const LIGHT_RADIUS := 6.0
const LIGHT_RAYS := 12
const LIGHT := Color(1.0, 0.95, 0.62, 0.85)
## The ground is joined in this many steps, so that none takes long.
const LAND_PARTS := 5


## All of steps() at once.
static func build(parent: Node3D, kit: Kit) -> Node3D:
	for step in steps(parent, kit):
		step.run.call()
	return parent.get_node("Surroundings") as Node3D


## The surroundings in small steps, to be run in order. Only the last one puts anything into `parent`, so a list that
## is thrown out before its end leaves nothing behind.
static func steps(parent: Node3D, kit: Kit) -> Array[Step]:
	# What is joined into the ground and into the sky, filled by the steps before the ones that join.
	var land: Array[Mesh] = []
	var places: Array[Transform3D] = []
	var clouds: Array[Mesh] = []
	var made: Dictionary[String, ArrayMesh] = {}
	var out: Array[Step] = []
	for from in range(-FAR_EACH_SIDE, FAR_EACH_SIDE + 1, HILLS_A_STEP):
		out.append(Step.new("far hills", _far_hills.bind(kit, from, land, places)))
	for from in range(-NEAR_EACH_SIDE, NEAR_EACH_SIDE + 1, HILLS_A_STEP):
		out.append(Step.new("near hills", _near_hills.bind(kit, from, land, places)))
	out.append(Step.new("hill trees", _hill_trees.bind(kit, land, places)))
	out.append(Step.new("lawn", _lawn.bind(kit, land, places)))
	out.append(Step.new("street", _street.bind(kit, land, places)))
	var houses: Array[Mesh] = []
	for roof in Houses.ROOFS:
		out.append(Step.new("row house", _row_house.bind(kit, roof, houses)))
	out.append(Step.new("row", _row.bind(kit, houses, land, places)))
	var joined: Array[Array] = []
	for part in LAND_PARTS:
		out.append(Step.new("land part", _join_part.bind(land, places, part, joined)))
	out.append(Step.new("land", func() -> void: made["land"] = _one_mesh(joined, kit.material)))
	var puffs := CLOUDS.size() * PUFFS.size()
	for from in range(0, puffs, PUFFS_A_STEP):
		out.append(Step.new("clouds", _cloud_part.bind(unshaded(kit, false), from, clouds)))
	out.append(Step.new("sky", func() -> void: made["sky"] = _sky(unshaded(kit, false), clouds)))
	out.append(Step.new("surround", _stand.bind(parent, kit, made), true))
	return out


static func _stand(parent: Node3D, kit: Kit, made: Dictionary[String, ArrayMesh]) -> void:
	var out := Node3D.new()
	out.name = "Surroundings"
	parent.add_child(out)
	TownMesh.node(out, "Land", made["land"])
	TownMesh.node(out, "Sky", made["sky"])
	var holder := Node3D.new()
	holder.name = "Crown"
	holder.visible = false
	out.add_child(holder)
	var crown := Crown.put_on(holder, kit.material)
	crown.position = Vector3.ZERO
	crown.scale = Vector3.ONE * CROWN_SCALE
	crown.visible = true
	TownMesh.node(holder, "Light", _light(unshaded(kit, true)))


## Shows or hides the big crown over the middle house; `tallest` is HouseSizes.height of the tallest house.
static func show_crown(surround: Node3D, shown: bool, tallest: float) -> void:
	lower_crown(surround, 0.0, tallest, Vector3.ZERO)
	(surround.get_node("Crown") as Node3D).visible = shown


## The crown on its way from its sky (share 0) to where its foot rests on a toy's head (`onto`, share 1), smaller as
## it comes down.
static func lower_crown(surround: Node3D, share: float, tallest: float, onto: Vector3) -> void:
	drop(surround.get_node("Crown") as Node3D, share, tallest, onto)


## lower_crown for this one crown: where there are several, each has its own way.
static func drop(holder: Node3D, share: float, tallest: float, onto: Vector3) -> void:
	var foot := Vector3(0, tallest + Layout.TOY_HIGH + CROWN_GAP, 0).lerp(onto, share)
	put(holder, foot, lerpf(1.0, CROWN_LOW_SIZE, share))


## A crown with its foot at `foot`, `size` times as large as it hangs in the sky.
static func put(holder: Node3D, foot: Vector3, size: float) -> void:
	holder.scale = Vector3.ONE * size
	holder.position = foot - Vector3(0, Crown.FOOT * CROWN_SCALE * size, 0)
	# A lobby may have cut its light smaller (house_crown_sky.gd).
	var light := holder.get_node("Light") as Node3D
	light.scale = Vector3.ONE
	light.position = Vector3.ZERO


## Layout.crowned with room for the crown over the houses, for the start of a party; Layout.over when `held`, over a
## page's own button.
static func start_camera(houses: int, tallest: float, view: Vector2, safe: Rect2, held := false) -> Transform3D:
	if held:
		return Layout.over(houses, tallest + CROWN_OVER, view, safe)
	return Layout.crowned(houses, tallest + CROWN_OVER, view, safe)


static func unshaded(kit: Kit, see_through: bool) -> StandardMaterial3D:
	var out := kit.material.duplicate() as StandardMaterial3D
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if see_through:
		out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return out


static func _add(mesh: Mesh, meshes: Array[Mesh], places: Array[Transform3D], at := Transform3D.IDENTITY) -> void:
	meshes.append(mesh)
	places.append(at)


# TownMesh.joined for the many corners of the ground: whole arrays are moved at once, which is several times faster
# than corner by corner. The parts have places, normals and colors and no index. One step's share of them: the meshes
# whose first corner falls into share `part` of LAND_PARTS, so the order stays and the shares are about alike.
static func _join_part(meshes: Array[Mesh], places: Array[Transform3D], part: int, into: Array[Array]) -> void:
	var counts: Array[int] = []
	var total := 0
	for mesh in meshes:
		counts.append((mesh as ArrayMesh).surface_get_array_len(0))
		total += counts[-1]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var first := 0
	for i in meshes.size():
		if first * LAND_PARTS / total == part:
			var arrays := (meshes[i] as ArrayMesh).surface_get_arrays(0)
			var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var painted: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			points.append_array(places[i] * at)
			# A normal turns by the inverse transpose; its length is not stored.
			normals.append_array(Transform3D(places[i].basis.inverse().transposed()) * facing)
			colors.append_array(painted)
		first += counts[i]
	into.append([points, normals, colors])


# The shares as one mesh, so one draw.
static func _one_mesh(shares: Array[Array], material: Material) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for share in shares:
		points.append_array(share[0])
		normals.append_array(share[1])
		colors.append_array(share[2])
	var whole := []
	whole.resize(Mesh.ARRAY_MAX)
	whole[Mesh.ARRAY_VERTEX] = points
	whole[Mesh.ARRAY_NORMAL] = normals
	whole[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, whole)
	out.surface_set_material(0, material)
	return out


# Domes sunk a little into the lawn, overlapping, so that together they close the view; the first step's part
# brings the grass with it.
static func _far_hills(kit: Kit, from: int, meshes: Array[Mesh], places: Array[Transform3D]) -> void:
	var m := Models.Mesher.new()
	if from == -FAR_EACH_SIDE:
		m.quad([Vector3(-HALF, -0.03, BACK_Z), Vector3(HALF, -0.03, BACK_Z), Vector3(HALF, -0.03, FRONT_Z),
			Vector3(-HALF, -0.03, FRONT_Z)], _richer(Kit.GRASS))
	for i in range(from, mini(from + HILLS_A_STEP, FAR_EACH_SIDE + 1)):
		m.ball(Vector3(i * 18.0, -1.0, BACK_Z), Vector3(15.0, 10.0 + posmod(i * 5, 4), 7.0), FAR_HILL,
			Vector2i(16, 6), PI * 0.55)
	_add(m.mesh(kit.material), meshes, places)


static func _near_hill_at(i: int) -> Vector3:
	return Vector3(i * 12.0 + posmod(i, 3), -1.0, -34.0 - posmod(i, 2) * 3.0)


static func _near_hill_radii(i: int) -> Vector3:
	return Vector3(10.0, 5.5 + posmod(i * 3, 4) * 0.7, 5.0)


static func _near_hills(kit: Kit, from: int, meshes: Array[Mesh], places: Array[Transform3D]) -> void:
	var m := Models.Mesher.new()
	for i in range(from, mini(from + HILLS_A_STEP, NEAR_EACH_SIDE + 1)):
		m.ball(_near_hill_at(i), _near_hill_radii(i), NEAR_HILLS[posmod(i, 2)], Vector2i(16, 6), PI * 0.55)
	_add(m.mesh(kit.material), meshes, places)


static func _hill_trees(kit: Kit, meshes: Array[Mesh], places: Array[Transform3D]) -> void:
	var tree := pale(Plants.far_tree(kit), kit.material, HILL_TREE_PALE)
	for i in range(-NEAR_EACH_SIDE, NEAR_EACH_SIDE + 1):
		var radii := _near_hill_radii(i)
		# On the dome's surface: its height there, from the ellipsoid.
		var side := HILL_TREE_AT.x * (1 if posmod(i, 2) == 0 else -1)
		var up := radii.y * sqrt(1.0 - pow(side / radii.x, 2.0) - pow(HILL_TREE_AT.y / radii.z, 2.0))
		var at := _near_hill_at(i) + Vector3(side, up - 0.3, HILL_TREE_AT.y)
		_add(tree, meshes, places, Transform3D(Basis.IDENTITY, at))


static func _lawn(kit: Kit, meshes: Array[Mesh], places: Array[Transform3D]) -> void:
	var at := Transform3D(Basis.from_scale(Vector3(HALF * 2.0, 1, 1)), Vector3(0, -0.02, MOWN_Z))
	_add(_toned(Ground.lawn(kit), kit.material), meshes, places, at)


static func _street(kit: Kit, meshes: Array[Mesh], places: Array[Transform3D]) -> void:
	_add(_toned(Ground.street(kit), kit.material), meshes, places, STREET_AT)


static func _row_house(kit: Kit, roof: Color, houses: Array[Mesh]) -> void:
	houses.append(pale(Houses.mesh(kit, roof), kit.material, PALE))


# The small houses with a tree or a bush between two of them, added to the lists to be joined.
static func _row(kit: Kit, houses: Array[Mesh], meshes: Array[Mesh], places: Array[Transform3D]) -> void:
	var tree := pale(Plants.far_tree(kit), kit.material, PALE)
	var bush := pale(Plants.bush(kit), kit.material, PALE)
	var size := Basis.from_scale(Vector3.ONE * ROW_SCALE)
	for i in range(-ROW_EACH_SIDE, ROW_EACH_SIDE + 1):
		var x := i * ROW_APART
		meshes.append(houses[posmod(i, houses.size())])
		places.append(Transform3D(size, Vector3(x, 0, ROW_Z - posmod(i, 2))))
		meshes.append(tree)
		places.append(Transform3D(size, Vector3(x + ROW_APART * 0.5, 0, ROW_Z - 3.0 + posmod(i, 3))))
		if posmod(i, 3) != 0:
			meshes.append(bush)
			places.append(Transform3D(size, Vector3(x + ROW_APART * 0.4, 0, ROW_Z + 7.0)))


## A copy of a mesh with that share of the sky's low color in every corner's: what stands far off.
static func pale(mesh: ArrayMesh, material: Material, share: float) -> ArrayMesh:
	return _recolored(mesh, material, func(color: Color) -> Color: return color.lerp(SKY_LOW, share))


static func _toned(mesh: ArrayMesh, material: Material) -> ArrayMesh:
	return _recolored(mesh, material, _richer)


static func _richer(color: Color) -> Color:
	return Color.from_hsv(color.h, minf(color.s * RICHER, 1.0), color.v * DIMMED, color.a)


# A copy of a mesh of one surface with every corner's color changed by `change`.
static func _recolored(mesh: ArrayMesh, material: Material, change: Callable) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in colors.size():
		colors[i] = change.call(colors[i])
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, material)
	return out


## A wall of sky at depth `z`, `half` wide each side, pale low down and blue above: by row its height and how blue.
static func wall(rows: Array[Vector2], half: float, z: float, material: Material) -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for i in rows.size() - 1:
		var low := rows[i]
		var high := rows[i + 1]
		# Two triangles, clockwise as seen from the front.
		for corner: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1),
				Vector2(1, 1)]:
			var row := high if corner.y > 0.0 else low
			points.append(Vector3(corner.x * half, row.x, z))
			colors.append(SKY_LOW.lerp(SKY, row.y))
	return painted_mesh(points, colors, material)


# The wall of sky with the clouds before it.
static func _sky(material: Material, clouds: Array[Mesh]) -> ArrayMesh:
	var parts: Array[Mesh] = [wall(SKY_ROWS, SKY_HALF, SKY_Z, material)]
	parts.append_array(clouds)
	var places: Array[Transform3D] = []
	places.resize(parts.size())
	places.fill(Transform3D.IDENTITY)
	return TownMesh.joined(parts, places, material)


## A flat mesh facing the front with a color at each corner, for what fades from one to another.
static func painted_mesh(points: PackedVector3Array, colors: PackedColorArray, material: Material) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.BACK)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, material)
	return out


static func _cloud_part(material: Material, from: int, clouds: Array[Mesh]) -> void:
	var m := Models.Mesher.new()
	for i in range(from, mini(from + PUFFS_A_STEP, CLOUDS.size() * PUFFS.size())):
		var cloud := CLOUDS[i / PUFFS.size()]
		var puff := PUFFS[i % PUFFS.size()]
		var radius := puff.z * cloud.z
		m.ball(Vector3(cloud.x + puff.x * cloud.z, cloud.y + puff.y * cloud.z, CLOUD_Z),
			Vector3(radius, radius * 0.72, radius * 0.6), Color.WHITE, Vector2i(10, 6))
	clouds.append(m.mesh(material))


# A glow that fades to nothing at its rim, with rays around it; its middle is at the crown's middle height.
static func _light(material: Material) -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var middle := Vector3(0, (Crown.FOOT + Crown.TIP) * 0.5 * CROWN_SCALE, LIGHT_Z)
	var clear := Color(LIGHT, 0.0)
	var wedges := LIGHT_RAYS * 2
	for i in wedges:
		# Every other wedge reaches farther: the rays.
		var reach := LIGHT_RADIUS * (1.0 if i % 2 == 0 else 0.6)
		var from := Vector3(cos(TAU * i / wedges), sin(TAU * i / wedges), 0)
		var to := Vector3(cos(TAU * (i + 1) / wedges), sin(TAU * (i + 1) / wedges), 0)
		# Clockwise as seen from the front.
		points.append_array(PackedVector3Array([middle, middle + to * reach, middle + from * reach]))
		colors.append_array(PackedColorArray([LIGHT, clear, clear]))
	return painted_mesh(points, colors, material)
