## The pale floors over a tower: one mesh and one draw, each floor one star's height (1.968) with its own small prize,
## see-through by the material's alpha, and standing by how far it has grown. Heights are sums by hand.
extends "res://tests/case.gd"

const HousePale := preload("res://scripts/house/house_pale.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Step := preload("res://scripts/town/town_step.gd")
const KeptState := preload("res://tests/kept_state.gd")

const NEAR := 0.01
## A floor of one star: 3 parts of 0.656.
const HIGH := 1.968
## The town's limit for one step.
const STEP_MOST_MS := 8.0


func test_the_floors_stack_in_one_surface_of_one_node() -> void:
	for count: int in [1, 2, 3]:
		var pale := _built(count, false, 4)
		eq(pale.mesh != null, true, "a mesh for %d" % count)
		if pale.mesh != null:
			eq(pale.mesh.get_surface_count(), 1, "one draw")
			eq(pale.get_child_count(), 0, "no more nodes")
			check(absf(pale.mesh.get_aabb().end.y - count * HIGH) < NEAR, "%d floors are %s high"
				% [count, pale.mesh.get_aabb().end.y])
			check(absf(pale.mesh.get_aabb().position.y) < NEAR, "foot at 0")
		pale.free()


func test_each_corner_is_marked_with_its_floor_and_stays_inside_it() -> void:
	var pale := _built(3, false, 4)
	var seen: Array[int] = [0, 0, 0]
	for i in _points(pale).size():
		var mark := _marks(pale)[i]
		var floor_at := int(mark.x)
		var y := _points(pale)[i].y
		if floor_at < 0 or floor_at > 2 or absf(mark.y - floor_at * HIGH) > NEAR \
				or y < mark.y - NEAR or y > mark.y + HIGH + NEAR:
			check(false, "a corner at %s is marked %s" % [y, mark])
			break
		seen[floor_at] += 1
	check(seen[0] > 0 and seen[1] > 0 and seen[2] > 0, "corners of each floor: %s" % [seen])
	pale.free()


func test_the_statue_is_made_once() -> void:
	HouseStatue._ahead.clear()
	var pale := HousePale.new()
	var waiting: Array[int] = []
	var kind := ""
	for step in pale.steps(3, false, PlayerLook.of_color(0), 4):
		if step.kind != kind:
			waiting.append(HouseStatue._ahead.size())
			kind = step.kind
		step.run.call()
	eq(waiting, [0, 1, 0] as Array[int], "statues waiting before the prizes, the floors and the commit")
	pale.free()


func test_the_prizes_are_cup_car_and_statue() -> void:
	var look := PlayerLook.of_color(0)
	var pale := _built(3, false, 4)
	var frame := HouseMesh.new()
	frame.add_pale_floor(4, 0.0, look.ink(), false)
	var bare := _points_of(frame.mesh(StandardMaterial3D.new())).size()
	var prizes: Array[HouseStatue] = [HouseCups.gold(look.ink()), HouseCups.car(look),
		HouseStatue.of("castle", look.ink())]
	for floor_at in 3:
		var corners := 0
		for mark in _marks(pale):
			corners += int(int(mark.x) == floor_at)
		var points: PackedVector3Array = prizes[floor_at].arrays[Mesh.ARRAY_VERTEX]
		eq(corners, bare + points.size(), "corners of floor %d" % floor_at)
	pale.free()


func test_it_is_see_through_by_the_materials_alpha_only() -> void:
	var pale := _built(3, false, 4)
	pale.show_pale(3.0, 0.5)
	for color in _colors(pale):
		if color.a > 0.86:
			check(false, "a corner is not see-through: %s" % color)
			break
	check(_colors(pale).size() > 0, "corners")
	var material := pale.material_override as ShaderMaterial
	eq(material != null, true, "its own material")
	if material != null:
		var albedo: Color = material.get_shader_parameter("albedo")
		check(absf(albedo.a - 0.5) < NEAR, "albedo alpha %s" % albedo.a)
	eq(pale.transparency, 0.0, "the node's transparency, which these renderers ignore")
	pale.free()


func test_a_plain_floor_is_in_the_players_ink_and_a_golden_one_in_gold() -> void:
	var look := PlayerLook.of_color(0)
	var plain := _built(1, false, 4)
	var golden := _built(1, true, 4)
	eq([_has(plain, look.ink()), _has(golden, look.ink(), 1.4)], [true, false], "ink on the frame's front")
	eq(_has(golden, Color("#ffd000")), true, "gold on the golden frame")
	plain.free()
	golden.free()


func test_it_stands_as_far_as_it_has_grown() -> void:
	var pale := _built(3, false, 4)
	eq(pale.visible, false, "nothing before it is shown")
	for case: Vector2 in [Vector2(0, 0), Vector2(1.5, 1.5), Vector2(3, 3), Vector2(5, 3), Vector2(1.5, 1.5),
			Vector2(0, 0), Vector2(-1, 0)]:
		pale.show_pale(case.x, 1.0)
		eq(pale.visible, case.y > 0.0, "seen at %s" % case.x)
		var material := pale.material_override as ShaderMaterial
		var grown: float = material.get_shader_parameter("grown") if material != null else -1.0
		check(absf(grown - case.y) < NEAR, "grown %s gives %s" % [case.x, grown])
	pale.show_pale(3.0, 0.0)
	eq(pale.visible, false, "nothing once faded")
	pale.free()


func test_shown_before_it_is_built_it_stands_when_built() -> void:
	var pale := HousePale.new()
	pale.show_pale(2.0, 1.0)
	eq(pale.visible, false, "nothing to see yet")
	_run(pale.steps(3, false, PlayerLook.of_color(0), 4))
	eq(pale.visible, true, "seen once built")
	pale.free()


func test_no_floors_leave_nothing() -> void:
	var pale := _built(3, false, 4)
	pale.show_pale(3.0, 1.0)
	_run(pale.steps(0, false, PlayerLook.of_color(0), 4))
	eq([pale.mesh == null, pale.visible], [true, false], "no mesh, not seen")
	pale.free()


func test_nothing_is_built_twice_and_no_step_takes_long() -> void:
	var look := PlayerLook.of_color(3)
	HouseCups._built.clear()
	HouseStatue._data.clear()
	var kinds: Array[String] = []
	var built: Array[HousePale] = []
	var best := await smallest(_pale_ms.bind(look, KeptState.new(), kinds, built), STEP_MOST_MS)
	check(best.size() >= 5, "steps for the prizes, three floors and the commit: %d" % best.size())
	for i in best.size():
		check(best[i] < STEP_MOST_MS, "%s took %.1f ms" % [kinds[i], best[i]])
		print("MEASURE pale step %s %.1f ms" % [kinds[i], best[i]])
	var pale := built[0]
	eq(pale.steps(3, false, look, 4).size(), 0, "steps for what stands")
	check(pale.steps(3, true, look, 4).size() > 0, "golden ones are built anew")
	pale.free()


# One go: new pale floors built from the stores as they were, each step's time in ms. `built` is left holding them.
func _pale_ms(look: PlayerLook, stores: KeptState, kinds: Array[String], built: Array[HousePale]) -> Array[float]:
	stores.restore()
	for old in built:
		old.free()
	built.clear()
	kinds.clear()
	built.append(HousePale.new())
	var took: Array[float] = []
	for step in built[0].steps(3, false, look, 4):
		var from := Time.get_ticks_usec()
		step.run.call()
		took.append((Time.get_ticks_usec() - from) / 1000.0)
		kinds.append(step.kind)
	return took


func _built(count: int, golden: bool, houses: int) -> HousePale:
	var pale := HousePale.new()
	_run(pale.steps(count, golden, PlayerLook.of_color(0), houses))
	return pale


func _run(steps: Array[Step]) -> void:
	for step in steps:
		step.run.call()


func _points(pale: HousePale) -> PackedVector3Array:
	return PackedVector3Array() if pale.mesh == null else _points_of(pale.mesh as ArrayMesh)


func _points_of(mesh: ArrayMesh) -> PackedVector3Array:
	if mesh.get_surface_count() == 0:
		return PackedVector3Array()
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return points


func _colors(pale: HousePale) -> PackedColorArray:
	if pale.mesh == null:
		return PackedColorArray()
	var colors: PackedColorArray = (pale.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	return colors


func _marks(pale: HousePale) -> PackedVector2Array:
	if pale.mesh == null:
		return PackedVector2Array()
	var marks: PackedVector2Array = (pale.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	return marks


# Whether a corner at the front, z over `front`, has this color.
func _has(pale: HousePale, want: Color, front := -10.0) -> bool:
	var points := _points(pale)
	var colors := _colors(pale)
	for i in points.size():
		var c := colors[i]
		if points[i].z > front and absf(c.r - want.r) + absf(c.g - want.g) + absf(c.b - want.b) < 0.012:
			return true
	return false
