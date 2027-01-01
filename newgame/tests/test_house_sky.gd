## The surroundings of the trophy houses: triangles, colors, the big crown, and that no picture the layout can ask for
## shows an end of the sky or the ground. Numbers come from the plan and from house_layout's public cameras.
extends "res://tests/case.gd"

const HouseCrown := preload("res://scripts/house/house_crown.gd")
const HouseSky := preload("res://scripts/house/house_sky.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Colors := preload("res://scripts/player_colors.gd")
const Plants := preload("res://scripts/town/town_plants.gd")

const VIEWS: Array[Vector2] = [Vector2(1920, 1080), Vector2(1280, 800), Vector2(1024, 768), Vector2(956, 440),
	Vector2(844, 390)]
## Plan section 5, limit 3.
const TRIANGLES_MOST := 22000
## In red, green, blue from 0 to 1: a quarter of a channel's whole range, about 64 of 255 steps. A sky or hill that far
## from a toy is a clearly other color; the pale greens nearest to a player's green are some 70 steps from it.
const APART_LEAST := 0.25
## Behind this depth and over this height stands only what belongs to the hills (the row of houses is nearer).
const HILL_Z := -28.0
const FLAT_Y := 0.2
## Columns of the picture that are looked through, 0 the left edge and 1 the right one.
const COLUMNS: Array[float] = [0.0, 0.125, 0.25, 0.375, 0.5, 0.625, 0.75, 0.875, 1.0]


func _surroundings() -> Node3D:
	var world := Node3D.new()
	HouseSky.build(world, Kit.new())
	var vp := SubViewport.new()
	vp.add_child(world)
	tree.root.add_child(vp)
	_mounted.append(vp)
	return world.get_child(0) as Node3D


func _meshes(under: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in under.find_children("*", "MeshInstance3D", true, false):
		out.append(node as MeshInstance3D)
	return out


# Every corner of the mesh in the world, surface by surface, three to a triangle.
func _corners(node: MeshInstance3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in node.mesh.get_surface_count():
		var arrays := node.mesh.surface_get_arrays(i)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			order = arrays[Mesh.ARRAY_INDEX]
		if order.is_empty():
			out.append_array(node.global_transform * points)
		for k in order:
			out.append(node.global_transform * points[k])
	return out


func _floors(count: int, stars: int) -> Array[HouseFloor]:
	var out: Array[HouseFloor] = []
	for i in count:
		out.append(HouseFloor.of("", stars))
	return out


# A foundation of 1.19, parts of 0.656 (2 and the stars to a floor) and a roof of 0.656.
func _tall(count: int, stars: int) -> float:
	return 1.19 + 0.656 * count * (2 + stars) + 0.656


func test_the_surroundings_are_at_most_22000_triangles() -> void:
	var surround := _surroundings()
	var sum := 0
	for node in _meshes(surround):
		var here := _corners(node).size() / 3
		print("  triangles %s: %d" % [node.get_parent().name + "/" + node.name, here])
		sum += here
		eq(node.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow from " + node.name)
	print("  triangles in all: %d" % sum)
	check(sum > 5000 and sum <= TRIANGLES_MOST, "triangles: %d, want 5000 to %d" % [sum, TRIANGLES_MOST])
	eq(_meshes(surround).size(), 4, "draws: land, sky, crown and its light")
	unmount()


## It stands by the dozen on the hills and along the title's street.
func test_a_far_tree_has_60_to_80_triangles() -> void:
	var tree_far := MeshInstance3D.new()
	tree_far.mesh = Plants.far_tree(Kit.new())
	tree.root.add_child(tree_far)
	_mounted.append(tree_far)
	var count := _corners(tree_far).size() / 3
	check(count >= 60 and count <= 80, "triangles: %d" % count)


func test_no_sky_cloud_or_hill_has_a_players_color() -> void:
	var surround := _surroundings()
	var seen: Dictionary[Color, bool] = {}
	for node in _meshes(surround):
		if node.name != &"Sky" and node.name != &"Land":
			continue
		for i in node.mesh.get_surface_count():
			var arrays := node.mesh.surface_get_arrays(i)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for k in points.size():
				if node.name == &"Sky" or (points[k].z < HILL_Z and points[k].y > FLAT_Y):
					seen[colors[k]] = true
	check(seen.size() >= 5, "sky, cloud and hill colors found: %d, want 5 or more" % seen.size())
	for color: Color in seen:
		for set_number in 3:
			for who in 8:
				var toy := Colors.of_set(set_number, who)
				var apart := Vector3(color.r - toy.r, color.g - toy.g, color.b - toy.b).length()
				check(apart >= APART_LEAST, "%s is %.2f from player %d of set %d" % [color.to_html(), apart, who,
					set_number])
	unmount()


func test_the_crown_is_hidden_until_it_is_shown() -> void:
	var surround := _surroundings()
	var crown := surround.get_node_or_null("Crown") as Node3D
	check(crown != null, "there is a crown")
	if crown != null:
		check(not crown.visible, "hidden at first")
		HouseCrown.show(surround, true, _tall(3, 1))
		check(crown.visible, "shown")
		for node in _meshes(crown):
			check(node.is_visible_in_tree(), "seen: " + node.name)
		HouseCrown.show(surround, false, _tall(3, 1))
		check(not crown.visible, "hidden again")
	unmount()


# The golden crown's rect in the picture, seen from `eye`.
func _on_screen(crown: MeshInstance3D, eye: Transform3D, view: Vector2) -> Rect2:
	var vp := SubViewport.new()
	vp.size = Vector2i(view)
	var camera := Camera3D.new()
	camera.fov = 26.0
	vp.add_child(camera)
	tree.root.add_child(vp)
	_mounted.append(vp)
	camera.transform = eye
	var corners := _corners(crown)
	var out := Rect2(camera.unproject_position(corners[0]), Vector2.ZERO)
	for point in corners:
		out = out.expand(camera.unproject_position(point))
	return out


func test_the_crown_is_in_the_picture_large_and_clear_of_the_title_plate() -> void:
	var surround := _surroundings()
	var holder := surround.get_node_or_null("Crown")
	check(holder != null, "there is a crown")
	if holder == null:
		unmount()
		return
	var crown := holder.get_node("Crown") as MeshInstance3D
	for view in VIEWS:
		var safe := Rect2(Vector2.ZERO, view)
		for houses in range(1, 9):
			for stars: int in [1, 3]:
				var what := "%s, %d houses, %d stars" % [view, houses, stars]
				HouseCrown.show(surround, true, _tall(3, stars))
				var rect := _on_screen(crown, HouseCrown.start_camera(houses, _tall(3, stars), view, safe), view)
				check(safe.encloses(rect), "%s: crown in the picture %s" % [what, rect])
				for taken in Layout.reserved(view, safe):
					check(not taken.intersects(rect), "%s: crown %s under %s" % [what, rect, taken])
				# Big: at least a twelfth of the picture's height.
				check(rect.size.y >= view.y / 12.0, "%s: crown only %.0f high" % [what, rect.size.y])
				# Over the toys, which reach 4.2 above a roof.
				for point in _corners(crown):
					check(point.y > _tall(3, stars) + 4.2, "%s: crown down at %.1f" % [what, point.y])
	unmount()


func test_nothing_of_the_surroundings_stands_before_the_houses() -> void:
	var surround := _surroundings()
	var standing := 0
	for node in _meshes(surround):
		if node.get_parent().name == &"Crown":
			continue
		var worst := -INF
		for point in _corners(node):
			if point.y > FLAT_Y:
				standing += 1
				worst = maxf(worst, point.z)
		# A house reaches back to -1.85; what stands must be well behind that.
		check(worst < -6.0, "%s: something stands at depth %.1f" % [node.name, worst])
	check(standing > 1000, "standing corners: %d" % standing)
	unmount()


# Every camera the layout can give for a view, and the start's.
func _cameras(view: Vector2) -> Array[Transform3D]:
	var safe := Rect2(Vector2.ZERO, view)
	var out: Array[Transform3D] = []
	for houses in range(1, 9):
		for stars: int in [1, 3]:
			out.append(HouseCrown.start_camera(houses, _tall(3, stars), view, safe))
			for count: int in [0, 3, 8]:
				out.append(Layout.row(houses, _tall(count, stars), view, safe))
	var feet := Layout.places(8)
	for count: int in [1, 8]:
		var low := _tall(count - 1, 3) - 0.656
		# One house or two, at the row's ends.
		for pair: Vector2i in [Vector2i(0, 0), Vector2i(7, 7), Vector2i(0, 1), Vector2i(0, 7)]:
			var chosen: Array[Vector3] = [feet[pair.x], feet[pair.y]]
			out.append(Layout.close(chosen, low, _tall(count, 3), view, safe))
		for progress: float in [0.0, 1.0]:
			out.append(Layout.phone(_floors(count, 3), view, safe, progress))
	return out


# The direction through a point of the picture, (0, 0) its top left and (1, 1) its bottom right.
func _ray(eye: Transform3D, view: Vector2, at: Vector2) -> Vector3:
	var tan_v := tan(deg_to_rad(13.0))
	return eye.basis * Vector3((at.x * 2.0 - 1.0) * tan_v * view.x / view.y, (1.0 - at.y * 2.0) * tan_v, -1.0)


func _box(surround: Node3D, node_name: String) -> AABB:
	var node := surround.get_node_or_null(node_name) as MeshInstance3D
	return AABB() if node == null else node.global_transform * node.mesh.get_aabb()


# Through every edge of the picture one sees the ground, or else the sky's wall.
func test_no_picture_reaches_past_the_sky_or_the_ground() -> void:
	var surround := _surroundings()
	var ground := _box(surround, "Land")
	var sky := _box(surround, "Sky")
	check(sky.size.x > 0.0 and ground.size.x > 0.0, "there are sky and land")
	var faults: Array[String] = []
	for view in VIEWS:
		for eye in _cameras(view):
			for u: float in COLUMNS:
				for v: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
					var way := _ray(eye, view, Vector2(u, v))
					var down := -eye.origin.y / way.y if way.y < 0.0 else INF
					var hit := eye.origin + way * down if down < INF else Vector3.INF
					if down < INF and hit.z >= ground.position.z:
						if hit.z > ground.end.z or hit.x < ground.position.x or hit.x > ground.end.x:
							faults.append("%s: ground ends before %s" % [view, hit])
						continue
					var wall := eye.origin + way * ((sky.position.z - eye.origin.z) / way.z)
					if (wall.x < sky.position.x or wall.x > sky.end.x or wall.y < sky.position.y
							or wall.y > sky.end.y):
						faults.append("%s: sky ends before %s" % [view, wall])
	eq(faults.size(), 0, "ends seen, first: %s" % [faults.slice(0, 3)])
	unmount()


func _hit(triangles: PackedVector3Array, from: Vector3, to: Vector3) -> bool:
	for i in range(0, triangles.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, triangles[i], triangles[i + 1], triangles[i + 2]) != null:
			return true
	return false


func test_the_grounds_far_edge_is_always_behind_a_hill() -> void:
	var surround := _surroundings()
	var land := surround.get_node_or_null("Land") as MeshInstance3D
	check(land != null, "there is land")
	if land == null:
		unmount()
		return
	var edge := _box(surround, "Land").position.z
	# The ground's own edge, not a hill's back: the farthest flat corner.
	var back := INF
	var hills := PackedVector3Array()
	var all := _corners(land)
	for i in range(0, all.size(), 3):
		var lowest := minf(all[i].y, minf(all[i + 1].y, all[i + 2].y))
		# A hill's sunk rim is under the lawn and is not the ground.
		if lowest > -0.1 and maxf(all[i].y, maxf(all[i + 1].y, all[i + 2].y)) <= FLAT_Y:
			back = minf(back, minf(all[i].z, minf(all[i + 1].z, all[i + 2].z)))
		elif minf(all[i].z, minf(all[i + 1].z, all[i + 2].z)) < -45.0:
			hills.append_array(all.slice(i, i + 3))
	check(back < -40.0 and back >= edge and not hills.is_empty(), "far ground at %.1f, hills %d" % [back, hills.size()])
	var faults: Array[String] = []
	var looked := 0
	for view in VIEWS:
		var half := tan(deg_to_rad(13.0)) * view.x / view.y
		for eye in _cameras(view):
			var depth := (Vector3(0, 0, back) - eye.origin).dot(-eye.basis.z)
			for u: float in COLUMNS:
				# A hair to the side, so that no look runs exactly along the seam between two triangles of a hill.
				var point := Vector3(eye.origin.x + (u * 2.0 - 1.0) * half * depth + 0.013, 0.05, back)
				looked += 1
				if not _hit(hills, eye.origin, point):
					faults.append("%s: edge seen at x %.0f from %s" % [view, point.x, eye.origin])
	check(looked > 1000, "looked %d times" % looked)
	eq(faults.size(), 0, "edge seen, first: %s" % [faults.slice(0, 3)])
	unmount()


# Where `point` is on a 1920x1080 picture seen from `eye`.
func _px(eye: Transform3D, point: Vector3) -> Vector2:
	var focal := 540.0 / tan(deg_to_rad(Layout.FOV_DEG) * 0.5)
	var seen := eye.affine_inverse() * point
	return Vector2(960.0 + seen.x / -seen.z * focal, 540.0 - seen.y / -seen.z * focal)


func test_a_crowned_row_stands_in_the_middle_while_its_prizes_are_large_and_off_the_button() -> void:
	var view := Vector2(1920, 1080)
	# The goal page's foundations: 1.846 of foundation and roof, three pale floors of 1.968 each.
	var tallest := 1.846 + 3.0 * 1.968
	var eye := HouseCrown.start_camera(4, tallest, view, Rect2(Vector2.ZERO, view))
	check(absf(eye.origin.x) < 0.001, "four houses stand in the middle, camera at %.2f" % eye.origin.x)
	# A 1-star opening is 1.353 high; the foundation under the lowest one is 1.19.
	var opening := _px(eye, Vector3(0, 1.19, 0)).y - _px(eye, Vector3(0, 1.19 + 1.353, 0)).y
	check(opening >= 60.0, "a 1-star prize is %.1f px" % opening)
	# The button: 440 x 129.6, 12 from the right edge and 10 from the bottom.
	var button := Rect2(1468.0, 940.4, 440.0, 129.6)
	for foot in Layout.places(4):
		# Half a foundation: (4.55 wide + 0.62) / 2.
		for x: float in [-2.585, 2.585]:
			var at := _px(eye, foot + Vector3(x, 0, 1.5))
			check(not button.has_point(at), "a foundation's corner at %s is on the button" % at)
	# Eight houses between wide cuts cannot be 60 px in the middle: they keep moving left.
	var full := HouseCrown.start_camera(8, tallest, view, Rect2(200.0, 0.0, 1520.0, 1080.0))
	check(_px(full, Vector3.ZERO).x < 930.0, "eight houses move left, their middle at %.0f" % _px(full, Vector3.ZERO).x)
