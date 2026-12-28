## The light of the big screen's party race: the speed scene's sun and sky, at the loop's own strengths. Nothing here
## casts a shadow, so the sun has none: with them this renderer draws the whole picture's light a second time and adds
## the two. These four were fitted, channel by channel, so that one pass comes as near as it can to the look of those
## two; the flat ground matches, the faces turned from the sun differ a little.
extends RefCounted

const View := preload("res://scripts/speed_view.gd")

const AMBIENT_COLOR := Color("#d8dce4")
const AMBIENT_ENERGY := 0.35
const SUN_COLOR := Color("#ddd8ce")
const SUN_ENERGY := 1.1


static func add(parent: Node3D) -> void:
	var view := View.new()
	view.build_light(parent, false)
	view.env.ambient_light_color = AMBIENT_COLOR
	view.env.ambient_light_energy = AMBIENT_ENERGY
	view.sun.light_color = SUN_COLOR
	view.sun.light_energy = SUN_ENERGY
	view.camera.free()
