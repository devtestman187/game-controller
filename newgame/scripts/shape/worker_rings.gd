## The rings at the feet of one board's toys on the big screen, drawn as one: one white ring mesh, and each toy's color
## on its own copy. It reads the toys, and hides each toy's own ring.
extends MultiMeshInstance3D

const Toy := preload("res://scripts/shape/worker_toy.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")

## The color each copy was last given, by toy.
var colors: Array[Color] = []


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Room for this many toys; before follow().
func fill(count: int) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = Meshes.plain_ground()
	many.instance_count = count
	# The toys walk over the whole board: never left out for where they started.
	many.custom_aabb = AABB(Vector3(-40, -10, -40), Vector3(260, 60, 180))
	multimesh = many
	colors.resize(count)


## Puts each toy's ring under its feet; "shown" says which toys are on the screen.
func follow(toys: Array[Toy], shown: Array[bool]) -> void:
	visible = shown.has(true)
	for i in toys.size():
		var toy := toys[i]
		toy.ring.visible = false
		var size := Basis.IDENTITY if shown[i] else Basis.from_scale(Vector3.ZERO)
		multimesh.set_instance_transform(i, Transform3D(size, toy.ring.position))
		colors[i] = toy.ring_color()
		multimesh.set_instance_color(i, colors[i])
