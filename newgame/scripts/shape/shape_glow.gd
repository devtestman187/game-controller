## The pieces shine softly by themselves at dusk, as if lit from inside, so that their colors stay apart from the
## blue board. Each piece has a material of its own for it; by day the shine is off and they look as on the board.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Models := preload("res://scripts/models.gd")

## The shine's linear luminance at full dusk: a floor that lifts the dark colors off the board (1.6 to 1 and more),
## and a share of the color's own, so that the light colors stay the lighter ones.
const LEAST_LIGHT := 0.11
const OWN_LIGHT := 0.4


## A copy of the board's material that can shine in this color; it does not yet.
static func material(base: Material, color: Color) -> BaseMaterial3D:
	var out := base.duplicate() as BaseMaterial3D
	out.emission_enabled = true
	out.emission = shine_of(color)
	out.emission_energy_multiplier = 0.0
	return out


## The color's own hue at the dusk's luminance (sRGB in and out).
static func shine_of(color: Color) -> Color:
	var linear := color.srgb_to_linear()
	var own := linear.get_luminance()
	var wanted := LEAST_LIGHT + OWN_LIGHT * own
	var lit := linear * (wanted / own) if own > 0.0 else Color(wanted, wanted, wanted)
	return Color(minf(lit.r, 1.0), minf(lit.g, 1.0), minf(lit.b, 1.0)).linear_to_srgb()


## A shining shape, drawn once under the board so that the shader is compiled before the ending.
static func warm_up_node() -> MeshInstance3D:
	var mesher := Models.Mesher.new()
	mesher.box(Vector3.ZERO, Vector3.ONE, Color.WHITE)
	var out := MeshInstance3D.new()
	out.name = "GlowWarmUp"
	out.mesh = mesher.mesh(material(Kit.new().material, Color.WHITE))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
