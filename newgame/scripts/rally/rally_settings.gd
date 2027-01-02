## The night's settings of one race. The defaults are a normal race.
extends RefCounted

const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const DriftTiming := preload("res://scripts/rally/drift_timing.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## The night's round number; part of the seed.
var race_round := 0
## How much the game helps cars stay on the road.
var help := SteeringHelp.Help.LIGHT
## How soon drifts start and reach level 1.
var drift := DriftTiming.Timing.NORMAL
## The "New" drift (rally_new_drift.gd) for every car, and with it the faster base speed and the cost of turning.
var new_drift := false
## Laps a car must run to finish.
var laps := Rules.LAPS_NORMAL
## Multiplies the hard stop (a slower night gets a longer race).
var timer_scale := 1.0
## Car speed setting: 1 is the usual pace. Boosts, drifts, items and the clocks keep their seconds.
var speed := 1.0
## Car size setting, 1 to 0.5: cars touch closer and every item's reach and the rabbit's half-length shrink with it.
var car_size := 1.0
## With a countdown the cars stay frozen for the first seconds.
var countdown := false
## Ramps on the track. Off by default, as in today's game.
var ramps := false
## The jump length setting, in tiles (0.5 to 2); a ramp's straight may cut it shorter.
var jump_tiles := 1.0
## False takes the puddles, cones and shield off the track; bolts, pads and the rabbit stay.
var hazards := true
## Touching cars hop apart and the game is told who bumped whom. Off by default: today's soft push alone.
var bump := false
## How strong a kick a bump gives (rally_kick.gd), 0 for none: today's bump.
var kick_strength := 0.0
## Each computer driver keeps its own line across the road and goes round a car close ahead. Off by default: today's
## drivers.
var driver_lines := false
