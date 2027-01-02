## The sound effects: each kind's files and how loud it is beside the music. The levels have their home here.
extends RefCounted

const FOLDER := "res://assets/sounds"
## The fireworks, by what is seen: a ball, one with crackle, hanging golden trails, and the four of the finale.
const FIREWORK := &"firework"
const CRACKLE := &"firework_crackle"
const RAIN := &"firework_rain"
const FINALE := &"firework_finale"
const CROWN := &"crowd_crown"
const TROPHY := &"crowd_trophy"
const FINISH := &"crowd_finish"
const OPENING := &"crowd_opening"
const TIRE := &"tire"
const GRAVEL := &"gravel"
## The race's short ones.
const BUMP := &"bump"
const HEDGE := &"hedge"
const TAKEOFF := &"takeoff"
const LANDING := &"landing"
const BOOST := &"boost"
const BOLT := &"bolt"
const COUNT := &"count"
const GO := &"go"

## The bus of all effects stands at the "Sounds" loudness, 60% at first as the music does; each kind is this far under
## it.
const FIREWORK_DB := 0.0 # as loud as the music at the same step
const CROWN_DB := 0.0 # the crown's crowd too
const CROWD_DB := -6.0 # the other crowds
const TIRE_DB := -10.0
const GRAVEL_DB := -20.0 # low and unobtrusive
const BUMP_DB := -8.0 # two cars
const HEDGE_DB := -10.0
const TAKEOFF_DB := -12.0
const LANDING_DB := -10.0
const BOOST_DB := -10.0
const BOLT_DB := -14.0 # many in a lap
const COUNT_DB := -10.0
const GO_DB := -8.0
const ENGINE_DB := -9.0 # one engine alone; more are each lower (engine_sounds.gd)
## For the hosts: while their voices are on, the count's beeps are this much lower; while somebody talks, crowds and
## the other effects go down this far.
const BEEPS_UNDER_VOICES_DB := -4.0
const CROWDS_UNDER_TALK_DB := -5.0
const EFFECTS_UNDER_TALK_DB := -3.0
## By engine type, what each of its six loops is turned down by; 0 for one not listed. To the ear (A-weighted) the
## files are alike at cruising, but these boost by more than 5 dB over it.
const ENGINE_TRIM_DB: Dictionary[String, Array] = {
	"car": [0.0, 0.0, 0.0, 0.0, -2.5, -2.9],
	"moto": [0.0, 0.0, 0.0, 0.0, 0.0, -0.9],
}

## Never a noise: the short ones. One kind at most once in SHORT_GAP_S on the whole screen (bolts lie close together:
## BOLT_GAP_S), at most KIND_VOICES_MOST of a kind and SHORT_VOICES_MOST in all at once. What is over is left out.
const SHORT: Array[StringName] = [BUMP, HEDGE, TAKEOFF, LANDING, BOOST, BOLT, COUNT, GO]
const SHORT_GAP_S := 0.15
const BOLT_GAP_S := 0.08
const KIND_VOICES_MOST := 2
const SHORT_VOICES_MOST := 6
## A shared picture of two or more people hears every car: its bolts and boosts lie further apart and its bolts are
## lower, or a race of four is a noise.
const BOLT_CROWD_GAP_S := 0.35
const BOOST_CROWD_GAP_S := 0.5
const BOLT_CROWD_DB := -4.0
## A drift has to hold this long for its sound, and a car's tires rest this long after their last one began to fade.
const TIRE_HOLD_S := 0.15
const TIRE_REST_S := 0.6

## By kind: the files' numbers, first and last; 0 for a file with none.
const FILES: Dictionary[StringName, Array] = {
	FIREWORK: ["firework-ball", 1, 3], CRACKLE: ["firework-crackle", 1, 2],
	RAIN: ["firework-rain", 1, 2], FINALE: ["firework-finale", 1, 1], CROWN: ["crowd-crown", 1, 4],
	TROPHY: ["crowd-trophy", 1, 6], FINISH: ["crowd-finish", 1, 4], OPENING: ["crowd-opening", 1, 4],
	TIRE: ["tire", 1, 3], GRAVEL: ["gravel", 1, 2], BUMP: ["bump", 1, 2], HEDGE: ["hedge", 1, 1],
	TAKEOFF: ["takeoff", 1, 1], LANDING: ["landing", 1, 1], BOOST: ["boost", 1, 2], BOLT: ["bolt", 1, 2],
	COUNT: ["count", 1, 1], GO: ["go", 1, 1],
}
const LEVELS_DB: Dictionary[StringName, float] = {
	FIREWORK: FIREWORK_DB, CRACKLE: FIREWORK_DB, RAIN: FIREWORK_DB, FINALE: FIREWORK_DB, CROWN: CROWN_DB, TROPHY: CROWD_DB, FINISH: CROWD_DB,
	OPENING: CROWD_DB, TIRE: TIRE_DB, GRAVEL: GRAVEL_DB, BUMP: BUMP_DB, HEDGE: HEDGE_DB, TAKEOFF: TAKEOFF_DB,
	LANDING: LANDING_DB, BOOST: BOOST_DB, BOLT: BOLT_DB, COUNT: COUNT_DB, GO: GO_DB,
}


static func paths(kind: StringName) -> Array[String]:
	var stem: String = FILES[kind][0]
	var first: int = FILES[kind][1]
	var last: int = FILES[kind][2]
	var out: Array[String] = []
	for number in range(first, last + 1):
		out.append(FOLDER.path_join("%s-%d.ogg" % [stem, number]))
	return out


## Whether this file's sound can start while cars drive, and so must start at no cost. The crowds and fireworks start once.
static func starts_while_driving(path: String) -> bool:
	for kind: StringName in FILES:
		if (kind in SHORT or moves_with_cars(kind)) and path in paths(kind):
			return true
	return false


static func engine_trim_db(type: String, step: int) -> float:
	return ENGINE_TRIM_DB[type][step] if ENGINE_TRIM_DB.has(type) else 0.0


## Fireworks and crowds: the music makes room for them.
static func dips_music(kind: StringName) -> bool:
	return kind in [FIREWORK, CRACKLE, RAIN, FINALE, CROWN, TROPHY, FINISH, OPENING]


## What sounds while cars move: a race that stands has none of it.
static func moves_with_cars(kind: StringName) -> bool:
	return kind == TIRE or kind == GRAVEL


## What the hosts take from a kind's level. `on`: their switch; `talk`: 1 while somebody talks, 0 when not. The
## beeps have their own amount and no more under a sentence.
static func voices_db(kind: StringName, on: bool, talk: float) -> float:
	if kind in [COUNT, GO]:
		return BEEPS_UNDER_VOICES_DB if on else 0.0
	var crowd := kind in [CROWN, TROPHY, FINISH, OPENING]
	return talk * (CROWDS_UNDER_TALK_DB if crowd else EFFECTS_UNDER_TALK_DB)


## `crowded`: on a shared picture of two or more people.
static func gap_s(kind: StringName, crowded: bool) -> float:
	if crowded and kind == BOOST:
		return BOOST_CROWD_GAP_S
	if kind == BOLT:
		return BOLT_CROWD_GAP_S if crowded else BOLT_GAP_S
	return SHORT_GAP_S


static func level_db(kind: StringName, crowded: bool) -> float:
	return LEVELS_DB[kind] + (BOLT_CROWD_DB if crowded and kind == BOLT else 0.0)
