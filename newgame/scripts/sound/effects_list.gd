## The sound effects: each kind's files and how loud it is beside the music. The levels have their home here.
extends RefCounted

const FOLDER := "res://assets/sounds"
const FIREWORK := &"firework"
## The whole show, for the party's end.
const SHOW := &"show"
const CROWN := &"crowd_crown"
const TROPHY := &"crowd_trophy"
const FINISH := &"crowd_finish"
const OPENING := &"crowd_opening"
const TIRE := &"tire"
const GRAVEL := &"gravel"

## The bus of all effects stands where the music does at its first loudness, 60%; each kind is this far under it.
const BUS_SHARE := 0.6
const FIREWORK_DB := 0.0 # as loud as the music
const CROWN_DB := 0.0 # the crown's crowd too
const CROWD_DB := -6.0 # the other crowds
const TIRE_DB := -10.0
const GRAVEL_DB := -20.0 # low and unobtrusive

## By kind: the files' numbers, first and last; 0 for a file with none.
const FILES: Dictionary[StringName, Array] = {
	FIREWORK: ["firework", 1, 2], SHOW: ["firework", 3, 3], CROWN: ["crowd-crown", 1, 4],
	TROPHY: ["crowd-trophy", 1, 6], FINISH: ["crowd-finish", 1, 4], OPENING: ["crowd-opening", 1, 4],
	TIRE: ["tire", 1, 3], GRAVEL: ["gravel", 1, 2],
}
const LEVELS_DB: Dictionary[StringName, float] = {
	FIREWORK: FIREWORK_DB, SHOW: FIREWORK_DB, CROWN: CROWN_DB, TROPHY: CROWD_DB, FINISH: CROWD_DB,
	OPENING: CROWD_DB, TIRE: TIRE_DB, GRAVEL: GRAVEL_DB,
}


static func paths(kind: StringName) -> Array[String]:
	var stem: String = FILES[kind][0]
	var first: int = FILES[kind][1]
	var last: int = FILES[kind][2]
	var out: Array[String] = []
	for number in range(first, last + 1):
		out.append(FOLDER.path_join("%s-%d.ogg" % [stem, number]))
	return out


## Fireworks and crowds: the music makes room for them.
static func dips_music(kind: StringName) -> bool:
	return kind != TIRE and kind != GRAVEL
