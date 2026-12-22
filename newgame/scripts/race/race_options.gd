## What a race is started with: the values a player can set, and the lap count. The session clamps them.
extends RefCounted

const SteeringHelp := preload("res://scripts/rally/steering_help.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")

## The car speed setting's range; 1 is today's pace.
const CAR_SPEED_MIN := 1.0
const CAR_SPEED_MAX := 5.0
## Where the computer drivers start: half strength.
const DRIVER_STRENGTH_DEFAULT := 0.5

var car_speed := CAR_SPEED_MIN
## In tiles; the range is the rules' own.
var jump_tiles := 1.0
var driver_strength := DRIVER_STRENGTH_DEFAULT
var help := SteeringHelp.Help.LIGHT
var laps := Rules.LAPS_NORMAL
