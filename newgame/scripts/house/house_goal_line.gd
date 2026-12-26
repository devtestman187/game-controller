## The thin gold line at the height to build up to, under the big crown. Unshaded, so that it is the same gold in both
## renderers, with a soft wider glow behind it to be seen from the sofa.
extends RefCounted

const NAME := "GoalLine"
const GOLD := Color("#ffc21a")
const GLOW := Color(1.0, 0.95, 0.62, 0.55)
## Long enough to show well past the crown, which is 8 wide, on both sides; thick enough to stay a few px on a small
## phone.
const LONG := 18.0
const THICK := 0.18
const GLOW_THICK := 0.5
## Just behind the glow's own place, both behind the crown's front.
const GLOW_Z := -0.1


## Puts the line at `height` under `parent`, moves it there, or takes it away for 0.
static func put(parent: Node3D, height: float) -> void:
	var line := parent.get_node_or_null(NAME) as Node3D
	if height <= 0.0:
		if line != null:
			parent.remove_child(line)
			line.free()
		return
	if line == null:
		line = make()
		parent.add_child(line)
	line.position = Vector3(0, height, 0)


## Where the line stands under `parent`; 0 without one.
static func height_in(parent: Node3D) -> float:
	var line := parent.get_node_or_null(NAME) as Node3D
	return 0.0 if line == null else line.position.y


## The line and its glow, not yet placed.
static func make() -> Node3D:
	var out := Node3D.new()
	out.name = NAME
	out.add_child(_bar(THICK, GOLD, 0.0))
	out.add_child(_bar(GLOW_THICK, GLOW, GLOW_Z))
	return out


static func _bar(thick: float, color: Color, z: float) -> MeshInstance3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	if color.a < 1.0:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shape := QuadMesh.new()
	shape.size = Vector2(LONG, thick)
	var out := MeshInstance3D.new()
	out.mesh = shape
	out.material_override = paint
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.position.z = z
	return out
