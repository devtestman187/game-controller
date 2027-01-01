## The rings at the feet of one board's toys on the big screen, drawn as one: one white ring mesh, and each toy's color
## on its own copy. It reads the toys, and hides each toy's own ring. A copy is written only when it changed.
extends MultiMeshInstance3D

const Toy := preload("res://scripts/shape/worker_toy.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Bits := preload("res://scripts/shape/worker_bits.gd")

## By toy, as its copy was last written: the color, and the place as (x, z, size), the size 0 for a toy not shown.
var colors: Array[Color] = []
var places := PackedVector3Array()


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Room for this many toys; before follow().
func fill(count: int) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = Meshes.plain_ground()
	many.instance_count = count
	many.custom_aabb = Bits.ANYWHERE
	multimesh = many
	colors.resize(count)
	places.resize(count)
	# Nowhere, so that the first follow() writes every copy.
	places.fill(Vector3.INF)


## Puts each toy's ring under its feet; "shown" says which toys are on the screen.
func follow(toys: Array[Toy], shown: Array[bool]) -> void:
	visible = shown.has(true)
	for i in toys.size():
		toys[i].ring.visible = false
		var feet := toys[i].spot()
		var place := Vector3(feet.x, feet.y, float(shown[i]))
		var color := toys[i].ring_color()
		if color != colors[i] or places[i] == Vector3.INF:
			colors[i] = color
			multimesh.set_instance_color(i, color)
		if place != places[i]:
			places[i] = place
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * place.z),
				Vector3(feet.x, Toy.GROUND_HIGH, feet.y)))
