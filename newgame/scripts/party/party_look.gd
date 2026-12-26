## A party player's look as it is saved: a color, an animal, a face and a hat. party_save.gd checks what a file says
## before it believes it.
extends "res://scripts/player_look.gd"

## The saved names, all of them. An older save has only the first two.
const SAVED: Array[String] = ["color", "hat", "animal", "face"]


func data() -> Dictionary:
	return {"color": color, "hat": hat, "animal": animal, "face": face}
