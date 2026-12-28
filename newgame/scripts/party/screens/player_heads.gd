## The head of a player, their animal with their face and hat, so that a child finds themselves by it; gray while they
## are away. head_picture.gd paints each once, and every page shows that same picture.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const HeadLook := preload("res://scripts/toys/head_picture_look.gd")
const Message := preload("res://scripts/join/message.gd")

## Whole, such a picture takes up to 5 ms; in this many bands none takes more than 1.5.
const OWN_PIECES := 6

## The head of somebody who is away.
const AWAY_COLOR := Color("#a6a6a6")


## The head of the look a player picked. `happy` is the winner's laugh.
static func for_look(look: PlayerLook, away := false, times := 1, happy := false) -> Texture2D:
	var drawn := HeadLook.new(look.animal, look.face, look.hat)
	return HeadPicture.paint(AWAY_COLOR if away else look.ink(), drawn, happy, times)


## One of the OWN_PIECES pieces that paint for_look()'s head of a player who is here, at its own size, for who builds
## ahead; nothing once it is painted. Each paints the first band still missing, however many the head's job has; the
## last does all that is left.
static func paint_piece(look: PlayerLook, happy: bool, piece: int) -> void:
	var drawn := HeadLook.new(look.animal, look.face, look.hat)
	var steps := HeadPicture.steps(look.ink(), drawn, happy, 1, OWN_PIECES)
	# The last band is small, so the picture is finished with it.
	for i in steps.size() if piece == OWN_PIECES - 1 else mini(1, steps.size()):
		steps[i].run.call()


## Drops what is half painted of such a head.
static func drop_pieces(look: PlayerLook, happy: bool) -> void:
	HeadPicture.abandon(look.ink(), HeadLook.new(look.animal, look.face, look.hat), happy)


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
