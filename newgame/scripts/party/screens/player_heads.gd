## The head of a player, their animal with their face and hat, so that a child finds themselves by it; gray while they
## are away. head_picture.gd paints each once, and every page shows that same picture.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const HeadLook := preload("res://scripts/toys/head_picture_look.gd")
const Message := preload("res://scripts/join/message.gd")

## The head of somebody who is away.
const AWAY_COLOR := Color("#a6a6a6")


## The head of the look a player picked. `happy` is the winner's laugh.
static func for_look(look: PlayerLook, away := false, times := 1, happy := false) -> Texture2D:
	var drawn := HeadLook.new(look.animal, look.face, look.hat)
	return HeadPicture.paint(AWAY_COLOR if away else look.ink(), drawn, happy, times)


## A phone's own look: what the host's last looks say, or the seat's until one has come.
static func own(looks: Message, seat: int) -> PlayerLook:
	return PlayerLook.of_seat(seat) if looks == null else looks.own_look()


## The look of the player who holds `color`, from the host's last looks; that color's own toy where they say nothing.
static func held(looks: Message, color: int) -> PlayerLook:
	var out := PlayerLook.of_seat(color + 1)
	if looks == null:
		return out
	var hat := looks.heads.substr(color, 1)
	var animal := looks.animals.substr(color, 1)
	var face := looks.faces.substr(color, 1)
	if hat.is_valid_int():
		out.hat = CarParts.PICKABLE_HATS[int(hat)]
	if animal.is_valid_int():
		out.animal = PlayerLook.ANIMALS[int(animal)]
	if face.is_valid_int():
		out.face = PlayerLook.FACES[int(face)]
	return out


## Where only the seat (1 to 8) is known: the title's row of heads.
static func of(seat: int, away := false, times := 1) -> Texture2D:
	return for_look(PlayerLook.of_seat(seat), away, times)
