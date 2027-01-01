## What the small toy shapes of a race share: one kind of paint, unlit so that a color reads the same from every side of
## the loop and in either renderer, and the flat piece that wheel and skid marks are made of.
extends RefCounted

const Models := preload("res://scripts/models.gd")


## Each shape's own colors, seen from both sides. With `fades` the color of its place says how far it has faded.
static func paint(fades := false) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.vertex_color_use_as_albedo = true
	out.vertex_color_is_srgb = true
	out.cull_mode = BaseMaterial3D.CULL_DISABLED
	if fades:
		out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return out


## A piece of a mark on the ground: 1 wide along x and 1 long along z, flat; it fades.
static func mark(color: Color) -> ArrayMesh:
	var m := Models.Mesher.new()
	var a := Vector3(-0.5, 0.0, -0.5)
	var b := Vector3(0.5, 0.0, -0.5)
	var c := Vector3(0.5, 0.0, 0.5)
	var d := Vector3(-0.5, 0.0, 0.5)
	m.flat(a, b, c, color, Vector3.UP)
	m.flat(a, c, d, color, Vector3.UP)
	return m.mesh(paint(true))
