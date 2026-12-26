## The party town's part of the loading screen's list (effects_ahead.gd): one small piece for each kind of material the
## town, its end and a phone's house draw, made as they make it.
extends RefCounted

const Entry := preload("res://scripts/effect_entry.gd")
const HouseEffects := preload("res://scripts/house/house_effects.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HousePaint := preload("res://scripts/house/house_paint.gd")
const HousePale := preload("res://scripts/house/house_pale.gd")
const HouseFree := preload("res://scripts/house/house_free.gd")
const GoalLine := preload("res://scripts/house/house_goal_line.gd")
const Surround := preload("res://scripts/house/house_sky.gd")
const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Daylight := preload("res://scripts/house/house_light.gd")
const DUSK_SHADER := preload("res://scripts/house/house_end_dusk.gdshader")

## The pieces are seen by the camera from this far.
const EYE_DEEP := 12.0


## The town's light and a camera for the pieces: a shader is made for the lights it is drawn under.
static func stage() -> Node3D:
	var out := Node3D.new()
	out.name = "Stage"
	Daylight.add(out)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 0, EYE_DEEP)
	camera.current = true
	out.add_child(camera)
	return out


static func entries() -> Array[Entry]:
	return [
		Entry.new("houses and golden flag", HouseEffects._flag),
		Entry.new("golden floors", HouseEffects._pale),
		Entry.new("toys, crown and land", HouseEffects._toys),
		Entry.new("free place", func() -> Node3D: return _box(HouseFree.paint())),
		Entry.new("goal line", GoalLine.make),
		Entry.new("sky", func() -> Node3D: return _painted_box(Surround.unshaded(Kit.new(), false))),
		Entry.new("crown light", func() -> Node3D: return _painted_box(Surround.unshaded(Kit.new(), true))),
		Entry.new("evening", HouseEffects._dusk),
		Entry.new("fireworks", Fireworks.warm_up_node),
	]


static func _flag() -> Node3D:
	var made := HouseMesh.new()
	made.add_flag(PlayerLook.of_color(0), 1, 0.0, true)
	return _node(made.mesh(HousePaint.material()), null)


static func _pale() -> Node3D:
	var paint := ShaderMaterial.new()
	paint.shader = HousePale.SHADER
	var made := HouseMesh.new()
	made.add_pale_floor(1, 0.0, Color.WHITE, true)
	return _node(made.mesh(paint), null)


static func _toys() -> Node3D:
	return _painted_box(Kit.new().material)


static func _dusk() -> Node3D:
	var paint := ShaderMaterial.new()
	paint.shader = DUSK_SHADER
	var quad := QuadMesh.new()
	return _node(quad, paint)


# A box with colored corners, as the town's meshes are.
static func _painted_box(paint: Material) -> Node3D:
	var made := Models.Mesher.new()
	made.box(Vector3.ZERO, Vector3.ONE, Color.WHITE)
	return _node(made.mesh(paint), null)


static func _box(paint: Material) -> Node3D:
	return _node(BoxMesh.new(), paint)


static func _node(mesh: Mesh, over: Material) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = over
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
