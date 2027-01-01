## How a piece dropped in a wrong place looks as time goes: its X stands, then fades, and the piece turns see-through
## and reddish as it does. The red line around it is the marks' and stays.
extends RefCounted

const Lie := preload("res://scripts/shape/shape_lie.gd")
const Shapes := preload("res://scripts/shape/shape_mark_meshes.gd")
const SHADER := preload("res://scripts/shape/shape_wrong_look.gdshader")

## Long enough to be seen and understood by a child who looks at the next piece already; then it only distracts.
const X_STANDS_S := 2.0
## Soft, and over before it is watched.
const X_FADES_S := 0.4
## The board's lines show under the piece, and it still is a piece.
const OPACITY := 0.5
## Red enough that a blue or green piece looks wrong too; the rest is its own color, by which it is known.
const RED_SHARE := 0.6
const GONE := &"gone"

## One for every board, kept for the run as the toys' paint is (worker_meshes.gd): nothing in it ever changes.
static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		var red := Shapes.WRONG
		_material.set_shader_parameter("red", Vector3(red.r, red.g, red.b))
		_material.set_shader_parameter("red_share", RED_SHARE)
		_material.set_shader_parameter("opacity", OPACITY)
	return _material


## How far this piece is on its way: 0 its own color under a full X, 1 see-through and reddish with no X left.
static func gone(lie: Lie) -> float:
	return clampf((lie.wrong_s - X_STANDS_S) / X_FADES_S, 0.0, 1.0) if lie.state == Lie.State.WRONG else 0.0


## Paints a board's piece as far as it is on its way. See-through, it throws no shadow: that would show under it.
static func paint(piece: MeshInstance3D, share: float) -> void:
	piece.material_override = material() if share > 0.0 else null
	piece.cast_shadow = shadow(share)
	if share > 0.0:
		piece.set_instance_shader_parameter(GONE, share)


## A piece half on its way, for the loading screen's first draw.
static func warm_up_node() -> Node3D:
	var piece := MeshInstance3D.new()
	piece.mesh = BoxMesh.new()
	paint(piece, 0.5)
	return piece


static func shadow(share: float) -> GeometryInstance3D.ShadowCastingSetting:
	return (GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if share > 0.0
		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
