## A party player's look as it is saved: a color and a hat, and nothing else can be picked. party_save.gd checks what
## a file says before it believes it.
extends "res://scripts/player_look.gd"

## The saved names, all of them.
const SAVED: Array[String] = ["color", "hat"]


func data() -> Dictionary:
	return {"color": color, "hat": hat}
