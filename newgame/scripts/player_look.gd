## How a player's toy looks: its color and its hat. Every screen and the race ask here.
extends RefCounted

const PlayerColors := preload("res://scripts/player_colors.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## The color's place in PlayerColors.COLORS.
var color: int
var hat: String


## A new toy has the first color and that color's hat.
func _init(color_index := 0, hat_name := CarParts.DEFAULT_HAT_BY_COLOR[0]) -> void:
	color = color_index
	hat = hat_name


func ink() -> Color:
	return PlayerColors.COLORS[color]


## The look that goes with a color, for a car of which only the color is known. A number past the colors wraps, so
## the answer is always a look that can be drawn.
static func of_color(color_index: int) -> PlayerLook:
	var at := posmod(color_index, PlayerColors.COLORS.size())
	return PlayerLook.new(at, CarParts.DEFAULT_HAT_BY_COLOR[at])


## The look of the player on this seat (seats count from 1). Nobody picks yet: it follows from the seat.
static func of_seat(seat: int) -> PlayerLook:
	return of_color(seat - 1)
