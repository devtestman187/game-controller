## The round stand a reward is on, in the finished models' units (about 25 to the rim), its foot at y = 0: a thick ring
## in the player's color with grass in it. A lot without a player has a wooden one.
extends RefCounted

const Models := preload("res://scripts/models.gd")

## Where a reward's own foot goes.
const HIGH := 4.6
const RADIUS := 24.6
const GRASS := Color("#8fce85")
const WOOD_TOP := Color("#c4925a")
const SIDES := 32


## The growth rings on a wooden stand's top, from the rim inward.
static func add_rings(m: Models.Mesher, ring: Color, between: Color) -> void:
	var colors: Array[Color] = [ring, between, ring, between]
	for i in colors.size():
		var radius := 18.0 - i * 4.5
		m.disc(Vector3(0, HIGH + 0.2 + i * 0.05, 0), Vector2(radius, radius), colors[i], SIDES)


## `shade` is how far the painted shade under what stands on it reaches from the middle; 0 for none.
static func add(m: Models.Mesher, rim: Color, top: Color, shade := 0.0) -> void:
	m.cylinder(Vector3(0, HIGH * 0.5, 0), Vector3(RADIUS, RADIUS, HIGH), rim, SIDES)
	m.disc(Vector3(0, HIGH + 0.1, 0), Vector2(22.0, 22.0), top, SIDES)
	if shade > 0.0:
		m.disc(Vector3(0, HIGH + 0.25, -1.5), Vector2(shade, shade), top.darkened(0.25), 16)
