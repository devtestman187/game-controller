## The town's standing pieces: built by small steps, repeated pieces drawn together and only moved for another number of
## lots, within the triangles left for scenery, with painted shade.
extends "res://tests/case.gd"

const Layout := preload("res://scripts/town/town_layout.gd")
const Pieces := preload("res://scripts/town/town_pieces.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Places := preload("res://scripts/town/town_places.gd")

## 53,000 for the whole town with 4 lots, less 4 x (2,500 for a front model + 3 x 800 for older cups) and
## 4 x 1,100 for toys.
const SCENERY_LIMIT := 29000
const REPEATED: Array[String] = ["Lawns", "Flowers", "Pickets", "Rails", "House0", "House1", "House2", "House3",
	"Woods", "Trees", "Bushes"]


func _built(count: int) -> Node3D:
	var holder := Node3D.new()
	var pieces := Pieces.new(holder)
	_run(pieces.steps(Layout.new(count)))
	return holder


func _run(steps: Array[Step]) -> void:
	for step in steps:
		step.run.call()


func _many(holder: Node3D, name: String) -> MultiMesh:
	var node := holder.get_node_or_null(name) as MultiMeshInstance3D
	check(node != null, name + " is drawn together")
	return node.multimesh if node != null else MultiMesh.new()


# The headless engine keeps no transforms, so only the number shown is read here; where they stand is checked on
# town_places, which the pieces take them from.
func _shown(many: MultiMesh) -> int:
	return many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count


func _mesh_triangles(mesh: Mesh) -> int:
	var total := 0
	for i in mesh.get_surface_count():
		total += (mesh as ArrayMesh).surface_get_array_len(i) / 3
	return total


func _triangles(holder: Node3D) -> int:
	var total := 0
	for node in holder.get_children():
		if node is MultiMeshInstance3D:
			var many := (node as MultiMeshInstance3D).multimesh
			total += _mesh_triangles(many.mesh) * _shown(many)
		elif node is MeshInstance3D:
			total += _mesh_triangles((node as MeshInstance3D).mesh)
	return total


func test_every_step_can_be_called_on_its_own() -> void:
	var first := Node3D.new()
	var count := Pieces.new(first).steps(Layout.new(4)).size()
	first.free()
	check(count >= 10, "the town is many small steps: got %d" % count)
	for i in count:
		var holder := Node3D.new()
		# A step does not keep its pieces alive: whoever runs it holds them.
		var pieces := Pieces.new(holder)
		var step: Step = pieces.steps(Layout.new(4))[i]
		step.run.call()
		eq(holder.get_child_count(), 1, "step %s makes its one node" % step.kind)
		holder.free()


func test_four_lots_leave_room_for_rewards_and_toys() -> void:
	var holder := _built(4)
	for count: int in [1, 4, 8]:
		var other := _built(count)
		print("town scenery triangles, %d lots: %d" % [count, _triangles(other)])
		other.free()
	var got := _triangles(holder)
	check(got > 10000 and got <= SCENERY_LIMIT, "scenery triangles: got %d, want at most %d" % [got, SCENERY_LIMIT])
	holder.free()


func test_the_far_trees_have_about_70_triangles() -> void:
	var holder := _built(4)
	var woods := _many(holder, "Woods")
	# 15 houses with 7 trees each.
	eq(_shown(woods), 105, "far trees")
	var got := _mesh_triangles(woods.mesh) if woods.mesh != null else 0
	check(got >= 60 and got <= 80, "triangles of a far tree: got %d, want about 70" % got)
	holder.free()


func test_each_neighbor_shares_one_fence() -> void:
	# A picket every 0.62. A narrow lot's back fence is 6.26 long: 11 pickets; a side is 8.6: 15. A wide lot's back
	# is 12.16: 21 pickets. One back per lot and one side more than there are lots.
	for case: Vector2i in [Vector2i(1, 51), Vector2i(2, 87), Vector2i(4, 119), Vector2i(8, 223)]:
		var holder := _built(case.x)
		eq(_shown(_many(holder, "Pickets")), case.y, "pickets with %d lots" % case.x)
		holder.free()


func test_every_lot_has_its_lawn() -> void:
	var xs: Array[float] = []
	for place in Places.lawns(Layout.new(4)):
		xs.append(snappedf(place.origin.x, 0.001))
		# A lot of 6.5 less 0.12 at each side.
		check(is_equal_approx(place.basis.x.x, 6.26), "lawn width: got %s, want 6.26" % place.basis.x.x)
	eq(xs, [-9.75, -3.25, 3.25, 9.75] as Array[float], "lawns")
	var holder := _built(4)
	eq(_shown(_many(holder, "Lawns")), 4, "lawns shown")
	holder.free()


func test_another_number_of_lots_moves_the_pieces_and_builds_nothing() -> void:
	var holder := Node3D.new()
	var pieces := Pieces.new(holder)
	_run(pieces.steps(Layout.new(4)))
	var before := _identities(holder)
	_run(pieces.steps(Layout.new(8)))
	eq(_identities(holder), before, "the same nodes and meshes")
	eq(_shown(_many(holder, "Lawns")), 8, "lawns for 8")
	eq(_shown(_many(holder, "Pickets")), 223, "pickets for 8")
	holder.free()


func _identities(holder: Node3D) -> Array[int]:
	var out: Array[int] = []
	for node in holder.get_children():
		out.append(node.get_instance_id())
		if node is MultiMeshInstance3D:
			out.append((node as MultiMeshInstance3D).multimesh.mesh.get_instance_id())
		else:
			out.append((node as MeshInstance3D).mesh.get_instance_id())
	return out


func test_repeated_pieces_are_drawn_together() -> void:
	var holder := _built(4)
	for name in REPEATED:
		check(_shown(_many(holder, name)) > 0, name + " has places")
	holder.free()


func test_no_tree_or_bush_stands_on_a_lot_or_the_street() -> void:
	for count: int in [1, 4, 8]:
		var layout := Layout.new(count)
		# The row of lots: 12.4 a lot up to 2, else 6.5.
		var half := count * (12.4 if count <= 2 else 6.5) * 0.5
		var seen := 0
		for place: Transform3D in Places.woods() + Places.trees(layout) + Places.bushes(layout):
			seen += 1
			var at := place.origin
			check(absf(at.x) > half or at.z < -8.4 or at.z > 5.7,
				"a tree or bush at %s is on the lots or street, %d lots" % [at, count])
		check(seen > 100, "trees and bushes looked at: %d" % seen)


func test_shade_is_painted_under_what_a_lot_holds() -> void:
	var holder := Node3D.new()
	var pieces := Pieces.new(holder)
	_run(pieces.steps(Layout.new(4)))
	eq(_shown(_many(holder, "ShadeToys")), 4, "under each toy")
	eq(_shown(_many(holder, "ShadeLow")), 4, "under each empty stand")
	eq(_shown(_many(holder, "ShadeTall")), 0, "no reward yet")
	pieces.set_held(0, 2, true)
	eq(_shown(_many(holder, "ShadeTall")), 3, "a newest and two older rewards")
	eq(_shown(_many(holder, "ShadeLow")), 3, "three stands still empty")
	holder.free()


func test_nothing_casts_a_shadow() -> void:
	var holder := _built(4)
	check(holder.get_child_count() > 0, "there are pieces")
	for node in holder.get_children():
		eq((node as GeometryInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, node.name)
	holder.free()
