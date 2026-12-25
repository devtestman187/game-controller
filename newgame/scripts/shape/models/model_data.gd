## One finished model as data: the mesh's arrays and all the game has to know about this model and no other. A builder
## in tools/models makes it, tools/build_model.gd saves it as data/shape/models/<id>.res, and the game loads that. The
## game holds no list of models and no number of any one of them.
extends Resource

## The shader places this many parts.
const MOST_PARTS := 12
## The plan's limit for the big model of one ending.
const MAX_TRIANGLES := 5000
## The limit for the light size of the same model, for where it stands small (a front yard).
const MAX_LIGHT_TRIANGLES := 2500
## The limit for the tiny size, a prize on one floor of a trophy house (house_statue.gd).
const MAX_TINY_TRIANGLES := 500
## The part that belongs to no piece: the stand.
const STAND := "extra"

## The mesh's corners, in the layout of ArrayMesh.add_surface_from_arrays. UV is (part, accent in the winner's color),
## UV2 is (only on a trophy, glow).
@export var arrays: Array = []
@export var triangles := 0
## The same of the light size: every part, in the same layout, with fewer triangles.
@export var light_arrays: Array = []
@export var light_triangles := 0
## The same of the tiny size.
@export var tiny_arrays: Array = []
@export var tiny_triangles := 0
## The parts' ids in the shader's order: the puzzle's piece ids and STAND.
@export var parts := PackedStringArray()
## Each part's middle, in model units with y = 0 at the stand's top.
@export var middles := PackedVector3Array()
## Each part's piece: the height of its back and how thick it gets on the reveal's stand. Unused for STAND.
@export var back_thick := PackedVector2Array()
## A one-color animal: in the ending each part comes in the color of its piece, and the model's own paint then runs over
## it (shape_reveal.gd). The corners the builder marked as the face come last.
@export var from_piece_colors := false
## Where the reveal's stand holds the model, on the stage.
@export var pivot := Vector3.ZERO
## The stand's top edge as the reveal sees it, and how far under it the stand's foot is.
@export var ground := 0.0
@export var base_height := 0.0
## The box around the model in every pose, from its foot.
@export var bounds := AABB()
## Which parts turn (bit i is part i), around which point and axis; degrees a second in the ending, and the seconds of
## one turn by itself. A model where nothing turns leaves the bits at 0 and puts hub - axle * 8, where the shader
## tucks what only a trophy has, inside its body.
@export var spin_parts := 0
@export var hub := Vector3.ZERO
@export var axle := Vector3.BACK
@export var spin_deg_per_s := 0.0
@export var spin_turn_s := 0.0
## The light in the glowing corners (glow over 0.9: windows) and in the fainter ones (cloth), by day and at dusk.
@export var window_day := 0.0
@export var window_dusk := 0.0
@export var cloth_day := 0.0
@export var cloth_dusk := 0.0

var _mesh: ArrayMesh
var _light: Resource


## True when the data can stand for a picture with these pieces.
func fits(ids: Array[String]) -> bool:
	var count := parts.size()
	if count > MOST_PARTS or middles.size() != count or back_thick.size() != count or arrays.size() != Mesh.ARRAY_MAX:
		return false
	return parts.has(STAND) and ids.all(func(id: String) -> bool: return parts.has(id))


## The light size as a model's data of its own, for ToyModel.new(); the same object at each call.
func light() -> Resource:
	if _light == null:
		_light = duplicate()
		_light.set("arrays", light_arrays)
		_light.set("triangles", light_triangles)
	return _light


## Main thread only. Made at the first call and shared by every model made from this data.
func mesh() -> ArrayMesh:
	if _mesh == null:
		_mesh = ArrayMesh.new()
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _mesh
