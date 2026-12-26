## The street behind the title: four towers with their toys, the crown, and the show on it. One clock moves everything
## (title_acts.gd says what happens when), so it can be handed from one page to another in the middle of it.
extends Node3D

const Step := preload("res://scripts/town/town_step.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const TitleName := preload("res://scripts/title/title_name.gd")

## The dragon has landed and the cheer is over. Once for each begin(true).
signal show_over

## How long the show at the app's start takes.
const SHOW_S := 8.5

## The name it moves; the page owns and places it. Null for none.
var name_sign: TitleName
## This device's own toy, which is the one that waves; null for none remembered. Set before steps().
var own_look: PlayerLook
## Which toy gets which prize this time; goes up each time the title returns. Set before steps().
var turn := 0
## The show's clock. It stands while `resting`.
var time_s := 0.0
## Behind another page: nothing moves.
var resting := false


## What is left to build, one small piece each. After the last one it can be seen.
func steps() -> Array[Step]:
	return []


func is_built() -> bool:
	return true


## With `show` from the first picture on, else calm at once: every floor there and the name whole.
func begin(show: bool) -> void:
	time_s = 0.0 if show else SHOW_S


func is_show_over() -> bool:
	return time_s >= SHOW_S


## Whether nothing large moves now, so that a picture that comes late would not be seen.
func is_calm() -> bool:
	return is_show_over()


## Fits the street between the name and the buttons: `area` is the safe area, no tower, toy or car reaches over
## `name_bottom` or under `buttons_top` (px), except the road under the buttons.
func lay_out(_area: Rect2, _name_bottom: float, _buttons_top: float) -> void:
	pass
