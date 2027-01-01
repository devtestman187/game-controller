## How the Rally's ending is lit: the show light on what stands on the podium, the whale and the vehicles, and the warm
## windows of the town. The sky and ground stay the evening's.
extends RefCounted

const Show := preload("res://scripts/race/race_podium_show.gdshader")
const Town := preload("res://scripts/race/race_podium_town.gdshader")

const FRONT := Vector3(0, 0, 1)
## The way to the show light: from the front, a little above and to the right.
const LIGHT_WAY := Vector3(0.3, 0.6, 0.75)
## What a face turned from it keeps, in linear light.
const SIDE_SHADE := 0.55
## A little warm.
const TINT := Vector3(1.0, 0.975, 0.93)
## The whale is not a player: it stays a little in the evening.
const WHALE_STRENGTH := 0.72
## The windows' color by day (speed_town.gd builds the houses with it) and what glows in them.
const WINDOW_DAY := Color("#7cc8f8")
const WINDOW_WARM := Color("#ffd878")
## How much of their day color houses and trees give off, in linear light.
const TOWN_FILL := 0.075


## A show light material; `strength` is how much of the day's color it gives.
static func show_paint(strength: float) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = Show
	out.set_shader_parameter("light_way", LIGHT_WAY.normalized())
	out.set_shader_parameter("side_shade", SIDE_SHADE)
	out.set_shader_parameter("tint", TINT)
	out.set_shader_parameter("strength", strength)
	out.set_shader_parameter("show", 0.0)
	return out


static func town_paint() -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = Town
	out.set_shader_parameter("window_day", Vector3(WINDOW_DAY.r, WINDOW_DAY.g, WINDOW_DAY.b))
	out.set_shader_parameter("window_warm", Vector3(WINDOW_WARM.r, WINDOW_WARM.g, WINDOW_WARM.b))
	out.set_shader_parameter("fill", TOWN_FILL)
	out.set_shader_parameter("show", 0.0)
	return out


## What the screen shows of this color on a face looking along `normal`, at full evening and full strength: the
## shader's sum.
static func shown(ink: Color, normal: Vector3) -> Color:
	var facing := smoothstep(-0.2, 0.6, normal.normalized().dot(LIGHT_WAY.normalized()))
	var light := lerpf(SIDE_SHADE, 1.0, facing)
	var day := ink.srgb_to_linear()
	return Color(day.r * light * TINT.x, day.g * light * TINT.y, day.b * light * TINT.z).linear_to_srgb()
