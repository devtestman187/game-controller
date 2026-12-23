## The pieces shine softly by themselves at dusk, as if lit from inside, so that their colors stay apart from the
## blue board. Each piece has a material of its own for it; by day the shine is off and they look as on the board.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const Models := preload("res://scripts/models.gd")

## The shine's linear luminance at full dusk: a floor that lifts the dark colors off the board (1.6 to 1 and more),
## and a share of the color's own, so that the light colors stay the lighter ones.
const LEAST_LIGHT := 0.11
const OWN_LIGHT := 0.4
## How high the sun stands over a face turned up, as in shape_evening.gd.
const SUN_ON_UP := preload("res://scripts/shape/shape_evening.gd").SUN_ON_UP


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


## Lets a material() of this color shine as at this dark (0 day, 1 dusk); its paint is already set. passes are the
## evening's (shape_evening.gd): all black, and the shine is the color's own. Else the renderer sums the lights itself,
## and the face toward the camera, which stands for the piece, gets as much more shine, or in a channel that would be
## too bright as much less paint, as brings that sum to Compatibility's two passes.
static func shine(paint: BaseMaterial3D, color: Color, dark: float, passes: PackedVector3Array) -> void:
	var own := shine_of(color)
	if passes[0] == Vector3.ZERO:
		paint.emission = own
		paint.emission_energy_multiplier = dark
		return
	# Compatibility multiplies the paint, its vertex color and the shine's energy as sRGB, and only then goes linear;
	# this renderer goes linear first. Near black the two differ.
	var there := (paint.albedo_color * color).srgb_to_linear()
	var shining := Color(own.r * dark, own.g * dark, own.b * dark).srgb_to_linear()
	var base_pass := there * _color(passes[1]) + shining
	var sun_pass := there * _color(passes[0]) * SUN_ON_UP
	var both := (base_pass.linear_to_srgb() + sun_pass.linear_to_srgb()).srgb_to_linear()
	var albedo := paint.albedo_color.srgb_to_linear() * color.srgb_to_linear()
	var lit := albedo * (_color(passes[3]) + _color(passes[2]) * SUN_ON_UP)
	var more := both - lit
	paint.emission = Color(maxf(more.r, 0.0), maxf(more.g, 0.0), maxf(more.b, 0.0)).linear_to_srgb()
	paint.emission_energy_multiplier = 1.0
	var less := Color(_kept(both.r, lit.r), _kept(both.g, lit.g), _kept(both.b, lit.b))
	paint.albedo_color = (paint.albedo_color.srgb_to_linear() * less).linear_to_srgb()


## The share of the paint that stays where its own light is already more than wanted.
static func _kept(wanted: float, lit: float) -> float:
	return wanted / lit if lit > wanted else 1.0


static func _color(rgb: Vector3) -> Color:
	return Color(rgb.x, rgb.y, rgb.z)


## A shining shape, drawn once under the board so that the shader is compiled before the ending.
static func warm_up_node() -> MeshInstance3D:
	var mesher := Models.Mesher.new()
	mesher.box(Vector3.ZERO, Vector3.ONE, Color.WHITE)
	var out := MeshInstance3D.new()
	out.name = "GlowWarmUp"
	out.mesh = mesher.mesh(material(Kit.new().material, Color.WHITE))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out
