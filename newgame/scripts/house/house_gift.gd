## The prize of a puzzle this build has no model of: a wrapped present on a stand, as mesh arrays like the other
## prizes'. Loaded by name when first needed (house_prizes.gd): the title's houses show only finished puzzles.
extends RefCounted

const Models := preload("res://scripts/models.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Stand := preload("res://scripts/town/town_stand.gd")


static func of(look: PlayerLook) -> Array:
	var m := Models.Mesher.new()
	var gold := HouseCups.GOLD[HouseCups.Tone.BODY]
	Stand.add(m, look.ink(), Stand.GRASS)
	m.box(Vector3(0, 17.0, 0), Vector3(24.0, 24.0, 24.0), gold)
	m.box(Vector3(0, 17.0, 0), Vector3(25.0, 25.0, 6.0), look.ink())
	m.box(Vector3(0, 17.0, 0), Vector3(6.0, 25.0, 25.0), look.ink())
	for side: float in [-1.0, 1.0]:
		m.ball(Vector3(side * 5.0, 32.0, 0), Vector3(5.5, 3.5, 4.0), look.ink(), Vector2i(8, 4))
	var from := m.mesh(null).surface_get_arrays(0)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
		out[slot] = from[slot]
	return out
