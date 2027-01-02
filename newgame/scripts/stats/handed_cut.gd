## What of a player's counts goes on to the record. The codec has checked types, ranges, games and parts, but takes any
## short plain word for a button, so a button the game does not have, which could be anybody's name, is left out here.
extends RefCounted

const TouchCount := preload("res://scripts/stats/touch_count.gd")

## The parts of a game's touch counts that are kept by button.
const BY_BUTTON: Array[String] = ["pr", "hs", "hm", "nm", "so", "rp"]
## The buttons that are counted: the race's two sides (host_counts.gd, phone_race_view.gd) and the Shape Race's pad
## (shape_pad.gd).
const BUTTONS: Array[String] = ["left", "right", "landing", "stick", "turn_left", "turn_right", "grab",
	TouchCount.EMPTY_NAME]


## `touch` by game, a copy of which is cut in place.
static func touch(said: Dictionary) -> Dictionary:
	var out := said.duplicate(true)
	for game: Dictionary in out.values():
		for part in BY_BUTTON:
			var map: Dictionary = game.get(part, {})
			for button: String in map.keys():
				if not BUTTONS.has(button):
					map.erase(button)
	return out
