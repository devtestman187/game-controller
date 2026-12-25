## The head of the player on a seat, as the race draws their driver, so that a child finds their car by it; gray while
## they are away. race_party_face.gd paints each once, and every page shows that same picture.
extends RefCounted

const PlayerLook := preload("res://scripts/player_look.gd")
const Face := preload("res://scripts/race/race_party_face.gd")

## The head of somebody who is away.
const AWAY_COLOR := Color("#a6a6a6")


## seat: 1 to 8. A party's car has the look of its player.
static func of(seat: int, away := false) -> Texture2D:
	var look := PlayerLook.of_seat(seat)
	return Face.paint(AWAY_COLOR if away else look.ink(), look.hat)
