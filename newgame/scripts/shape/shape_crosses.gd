## The X badges of one board's wrong pieces, drawn as one: one badge's mesh, and a copy for each piece, which fades by
## that piece's own time. Nothing is built after fill(), and a copy is written only when it changed.
extends MultiMeshInstance3D

const Board := preload("res://scripts/shape/shape_board.gd")
const Look := preload("res://scripts/shape/shape_wrong_look.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const PieceModels := preload("res://scripts/shape/shape_models.gd")
const Models := preload("res://scripts/models.gd")

## By copy: its piece, where it lies, and how strong it was last written (1 full, 0 gone, below 0 not yet).
var pieces := PackedInt32Array()
var places := PackedVector3Array()
var strengths := PackedFloat64Array()
## How often a copy's strength was written, for the tests.
var writes := 0


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The badge round (0, 0), which boards can share.
static func badge() -> ArrayMesh:
	var m := Models.Mesher.new()
	Shapes.cross_badge(m, Vector2.ZERO, 0.0)
	return m.mesh(Look.material())


## Room for this many; none is there yet.
func fill(mesh: ArrayMesh, count: int) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = count
	many.visible_instance_count = 0
	multimesh = many
	pieces = PackedInt32Array()


## The pieces that have an X from now on; each is to be put() in its place.
func mark(wrong: PackedInt32Array) -> void:
	if wrong == pieces:
		return
	pieces = wrong
	places.resize(wrong.size())
	strengths.resize(wrong.size())
	strengths.fill(-1.0)
	multimesh.visible_instance_count = wrong.size()


func put(index: int, at: Vector3) -> void:
	places[index] = at
	multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))


## Once each picture: every X as strong as its piece's time says. With none left to see, nothing is drawn.
func fade(board: Board) -> void:
	var seen := false
	for i in pieces.size():
		var strength := 1.0 - Look.gone(board.lies[pieces[i]])
		seen = seen or strength > 0.0
		if strength != strengths[i]:
			strengths[i] = strength
			writes += 1
			multimesh.set_instance_color(i, Color(Color.WHITE, strength))
	visible = seen


## A piece's shape and a badge in the see-through paint, for a first draw before the play (shape_celebration.gd): a copy
## is another kind of draw than a shape by itself. The caller owns it.
static func warm_up_node() -> MeshInstance3D:
	var out := PieceModels.warm_up_box("WrongWarmUp", Look.material(), Shapes.WRONG)
	out.set_instance_shader_parameter(Look.GONE, 1.0)
	var copies := new()
	copies.name = "Crosses"
	copies.fill(badge(), 1)
	copies.mark(PackedInt32Array([0]))
	copies.put(0, Vector3.ZERO)
	copies.multimesh.set_instance_color(0, Color.WHITE)
	out.add_child(copies)
	return out
