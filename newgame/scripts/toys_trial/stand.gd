## What the trial's pictures are made of: a lit viewport of its own, and a head alone or a whole toy standing in it.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")
const Light := preload("res://scripts/speed_view.gd")
const Meshes := preload("res://scripts/shape/worker_meshes.gd")
const Inked := preload("res://scripts/shape/worker_skin.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const Angel := preload("res://scripts/toys/angel.gd")

const PAPER := Color("#fdf6e6")
const INK := Color("#241c3c")
## The sun from over the viewer's left shoulder, for a camera that looks level.
const SUN := Vector3(0.3, -0.5, -1.0)
const LABEL_PX := 24


## A viewport with its own world, the paper behind and one sun.
static func view(size: Vector2i) -> SubViewport:
	var out := SubViewport.new()
	out.size = size
	out.own_world_3d = true
	out.msaa_3d = Viewport.MSAA_4X
	out.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var light := Light.new()
	light.build_light(out, false)
	light.env.background_color = PAPER
	light.sun.basis = Basis.looking_at(SUN.normalized())
	light.camera.free()
	return out


## A camera that looks level and straight back, `high` units from the picture's top to its bottom.
static func level_camera(parent: Node, high: float) -> Camera3D:
	var out := Camera3D.new()
	out.projection = Camera3D.PROJECTION_ORTHOGONAL
	out.size = high
	out.position = Vector3(0, 0, 60)
	parent.add_child(out)
	out.make_current()
	return out


static func label(parent: Node, text: String, middle: Vector2) -> void:
	var out := Label.new()
	out.text = text
	out.add_theme_font_size_override("font_size", LABEL_PX)
	out.add_theme_color_override("font_color", INK)
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	out.size = Vector2(320, LABEL_PX * 1.5)
	out.position = middle - out.size / 2.0
	parent.add_child(out)


static func part(parent: Node, mesh: Mesh, at := Transform3D.IDENTITY) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.transform = at
	parent.add_child(out)
	return out


## A head alone, of radius 1 round the node, with its hat and, for the angel, its halo.
static func head(look: PlayerLook, animal: String, angel: bool, face: Mesh) -> Node3D:
	var shown := Heads.of(animal)
	var color := look.ink()
	var m := Inked.new()
	m.ball(Vector3.ZERO, SpeedCars.SKULL, color.lightened(HeadMesh.PALER), Vector2i(18, 12))
	HeadMesh.add(m, shown, color)
	HeadMesh.add_hat(m, shown, color, look.hat)
	if angel:
		Angel.halo(m, shown.halo_high, HeadMesh.hat_top(shown, color, look.hat))
	m.outline(HeadMesh.EDGE)
	HeadMesh.add_details(m, shown, color)
	var out := Node3D.new()
	part(out, m.mesh(Meshes.material()))
	part(out, face)
	return out


## A whole toy standing with its feet at the node, facing +Z.
static func toy(look: PlayerLook, animal: String, face_name: String, face: Mesh) -> Node3D:
	var out := Node3D.new()
	part(out, ToyMeshes.body(look, animal, face_name, false))
	part(out, face, Meshes.head_place())
	return out
