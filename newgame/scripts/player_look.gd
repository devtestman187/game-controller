## How a player's toy looks: its color, its animal, its face and its hat. Every screen and the race ask here.
extends RefCounted

const PlayerColors := preload("res://scripts/player_colors.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Limits := preload("res://scripts/limits.gd")

## The animals and faces a player can pick. A new toy's animal is the one in its color's place.
const ANIMALS: Array[String] = ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]
const FACES: Array[String] = ["smile", "wink", "tongue", "teeth", "googly", "star", "cool", "angel"]
## What a toy with no hat wears until the animals are drawn, one for each animal in ANIMALS' order: the hat that the
## animal's color used to start with. The slice that draws the animals removes this and drawn_hat().
const STAND_IN_HATS: Array[String] = ["ears", "antenna", "bow", "cap", "tuft", "party", "cap", "bow"]
## What the game showed before there were animals: a saved "ears" is a bear with no hat.
const OLD_EARS := "ears"

## The color number, 0 to Limits.PLAYER_COLORS - 1: which color of the set in use.
var color: int
## One of the pickable hats; "" for a toy whose hat was taken off to be drawn.
var hat: String
var animal: String
var face: String


## With no animal named it is the color's own.
func _init(color_index := 0, hat_name := CarParts.NO_HAT, animal_name := "", face_name := FACES[0]) -> void:
	color = color_index
	hat = hat_name
	animal = animal_name if animal_name != "" else animal_of(color_index)
	face = face_name


func ink() -> Color:
	return PlayerColors.of(color)


## What a kept mesh or picture of this toy is filed under, with the hat where it matters: the color set in use, the
## color number, the animal and the face.
func paint_key() -> String:
	return "%d:%d:%s:%s" % [PlayerColors.active(), color, animal, face]


## The hat that is drawn.
func drawn_hat() -> String:
	return STAND_IN_HATS[ANIMALS.find(animal)] if hat == CarParts.NO_HAT else hat


func copy() -> PlayerLook:
	return PlayerLook.new(color, hat, animal, face)


## Takes the other look's hat, animal and face; the color stays.
func dress(from: PlayerLook) -> void:
	hat = from.hat
	animal = from.animal
	face = from.face


## Whether every part is one a player can have.
func is_pickable() -> bool:
	return color >= 0 and color < Limits.PLAYER_COLORS and CarParts.PICKABLE_HATS.has(hat) \
			and ANIMALS.has(animal) and FACES.has(face)


static func animal_of(color_index: int) -> String:
	return ANIMALS[posmod(color_index, ANIMALS.size())]


## A look from things that may be old, missing or unknown (a file, a message): each falls back on its own, and the
## color is taken as given.
static func read(color_index: int, hat_name: Variant, animal_name: Variant, face_name: Variant) -> PlayerLook:
	var out := PlayerLook.new(color_index)
	if typeof(hat_name) == TYPE_STRING and hat_name == OLD_EARS:
		out.animal = ANIMALS[0]
		return out
	if typeof(hat_name) == TYPE_STRING and CarParts.PICKABLE_HATS.has(hat_name):
		out.hat = hat_name
	if typeof(animal_name) == TYPE_STRING and ANIMALS.has(animal_name):
		out.animal = animal_name
	if typeof(face_name) == TYPE_STRING and FACES.has(face_name):
		out.face = face_name
	return out


## The look that goes with a color, for a car of which only the color is known. A number past the colors wraps, so
## the answer is always a look that can be drawn.
static func of_color(color_index: int) -> PlayerLook:
	return PlayerLook.new(posmod(color_index, Limits.PLAYER_COLORS))


## The look of the player on this seat (seats count from 1). Nobody picks yet: it follows from the seat.
static func of_seat(seat: int) -> PlayerLook:
	return of_color(seat - 1)
