## The daylight of the town's pictures: a warm sun and a cool light from all around, for the toys.
extends RefCounted

const Surround := preload("res://scripts/house/house_sky.gd")
const Plants := preload("res://scripts/town/town_plants.gd")

const SUN_COLOR := Color("#fff2da")
const SUN_ENERGY := 0.62
const AIR_COLOR := Color("#e8eeff")
const AIR_ENERGY := 0.5


## Adds the sky's background, the light from all around and the sun to `parent`.
static func add(parent: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Surround.SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AIR_COLOR
	env.ambient_light_energy = AIR_ENERGY
	var world := WorldEnvironment.new()
	world.name = "World"
	world.environment = env
	parent.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = SUN_COLOR
	sun.light_energy = SUN_ENERGY
	sun.shadow_enabled = false
	sun.basis = Basis.looking_at(Plants.SUN_WAY.normalized())
	parent.add_child(sun)
