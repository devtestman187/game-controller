## The head of the player on a seat, as the race draws their driver, so that a child finds their car by it; gray while
## they are away. race_party_face.gd paints each once, and every page shows that same picture.
extends RefCounted

const PlayerColors := preload("res://scripts/player_colors.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Face := preload("res://scripts/race/race_party_face.gd")

## The head of somebody who is away.
const AWAY_COLOR := Color("#a6a6a6")


## seat: 1 to 4. A party's car has the color and the hat of its player's seat.
static func of(seat: int, away := false) -> Texture2D:
	return Face.paint(AWAY_COLOR if away else PlayerColors.COLORS[seat - 1],
		CarParts.DEFAULT_HAT_BY_COLOR[seat - 1])
