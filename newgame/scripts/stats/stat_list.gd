## Every number the play stats may hold, with its key and what it tells. A key that is not here is not recorded.
## docs/play-stats.md says the same in plain words, and a test compares the keys. Per player and round the keys differ
## by game; the touch numbers (a player's touch:{<game name>:{...}}) are the same list for both.
extends RefCounted

const PartyResult := preload("res://scripts/party/party_result.gd")

## PLAYER: a round's `each` entry. ROUND: the round itself. TOUCH: a player's touch numbers for one game.
enum Part { PLAYER, ROUND, TOUCH }

## The lists that belong to no game: the host's pages, scenes, start and errors, and a player's join, errors and fun.
enum Other { PAGES, SCENES, SCENE, START, JOIN, PLAYER_MORE }

## The names a record gives the games.
const GAME_NAMES: Dictionary[int, String] = {PartyResult.Game.RALLY: "rally", PartyResult.Game.SHAPE_RACE: "shape"}

const _ROUND: Dictionary[String, String] = {
	"game": "which game", "timeS": "how long it ran, in seconds", "skipped": "it was skipped",
	"players": "how many people played", "winner": "the player who won", "winners": "the side that won",
	"draw": "nobody won", "frames": "pictures drawn, late ones and the slowest", "each": "one entry per player",
}
const _RALLY_ROUND: Dictionary[String, String] = {
	"leads": "changes of first place", "gapS": "seconds between the first and second player at the finish",
	"newDrift": "1 with the new drift, 0 with the old",
}
const _SHAPE_ROUND: Dictionary[String, String] = {
	"puzzle": "which puzzle", "done": "the puzzle was finished", "leftS": "seconds left",
	"placedBySide": "pieces placed by each side",
}
const _RALLY_PLAYER: Dictionary[String, String] = {
	"player": "the player's number", "place": "place at the finish", "laps": "laps done",
	"lapS": "each lap's time in seconds", "bolts": "bolts picked up", "wallHits": "times the wall was hit",
	"hitsGiven": "times another car was run into", "hitsTaken": "times run into", "gravelTrips": "trips into the gravel",
	"gravelS": "seconds in the gravel", "drift1": "drifts that reached level 1", "drift2": "drifts that reached level 2",
	"driftBoosts": "boosts after a drift", "pads": "speed pads", "jumps": "jumps", "puddles": "puddles hit",
	"cones": "cones hit", "shields": "shields used", "standInS": "seconds the computer drove for the player",
}
const _SHAPE_PLAYER: Dictionary[String, String] = {
	"player": "the player's number", "picked": "pieces picked up", "placed": "pieces placed", "wrong": "wrong drops",
	"wrongDist": "mean distance of wrong drops, as a share of the piece",
	"wrongDistMax": "largest distance of a wrong drop, as a share of the piece",
	"wrongDeg": "mean angle of wrong drops in degrees", "wrongDegMax": "largest angle of a wrong drop in degrees",
	"placeS": "median seconds from picking up to placing", "placeMaxS": "longest seconds from picking up to placing",
	"emptyGrabs": "Grab pressed with no piece in reach", "idleMaxS": "longest time without placing a piece",
	"hints": "times the hint showed where a piece goes",
}
## Key names of the old app (packages/metrics/lib/src/segment.dart), without its gyro, haptics and multi-press.
const _TOUCH: Dictionary[String, String] = {
	"touches": "fingers put down", "activeMs": "milliseconds of playing", "presses": "presses per button",
	"pressMs": "milliseconds held per button", "pressMaxMs": "longest hold per button",
	"empty": "taps on nothing, per cell of a coarse grid", "near": "taps just beside a button",
	"slide": "fingers that slid off a button", "rapid": "fast repeated taps",
	"sticks": "milliseconds the stick is used (touchMs) and at its edge (fullMs)",
}


const _PAGES: Dictionary[String, String] = {
	"title": "seconds on the title page", "lobby": "seconds on the lobby page", "setup": "seconds on the setup page",
	"goal": "seconds on the goal page", "card": "seconds on the game card page", "results": "seconds on the results page",
	"trophy": "seconds on the trophy page", "town": "seconds on the town page", "end": "seconds on the end page",
	"pause": "seconds on the pause page",
}
const _SCENES: Dictionary[String, String] = {
	"podium": "the podium scene", "trophy": "the trophy scene", "town": "the town scene", "end": "the end scene",
}
const _SCENE: Dictionary[String, String] = {"shown": "the scene was shown", "skipped": "the scene was skipped"}
const _START: Dictionary[String, String] = {
	"loadS": "seconds from app start to the title", "firstGameS": "seconds from app start to the first game",
}
const _JOIN: Dictionary[String, String] = {
	"tries": "tries to join", "tookS": "seconds the join took", "failed": "a count per reason a join failed",
}
const _PLAYER_MORE: Dictionary[String, String] = {
	"errors": "script errors on that player's device", "fun": "the answer to \"Was that fun?\": 3, 2 or 1",
}


## The keys of one of the lists that belong to no game, a copy. Empty for a list that does not exist.
static func other_keys(which: int) -> Array[String]:
	var found: Array[String] = []
	match which:
		Other.PAGES:
			found.assign(_PAGES.keys())
		Other.SCENES:
			found.assign(_SCENES.keys())
		Other.SCENE:
			found.assign(_SCENE.keys())
		Other.START:
			found.assign(_START.keys())
		Other.JOIN:
			found.assign(_JOIN.keys())
		Other.PLAYER_MORE:
			found.assign(_PLAYER_MORE.keys())
	return found


## The keys of one list, a copy. Empty for a game that has none.
static func keys(game: int, part: int) -> Array[String]:
	var found: Array[String] = []
	if not GAME_NAMES.has(game):
		return found
	var rally := game == PartyResult.Game.RALLY
	match part:
		Part.PLAYER:
			found.assign((_RALLY_PLAYER if rally else _SHAPE_PLAYER).keys())
		Part.ROUND:
			found.assign(_ROUND.keys() + (_RALLY_ROUND if rally else _SHAPE_ROUND).keys())
		Part.TOUCH:
			found.assign(_TOUCH.keys())
	return found


## Whether this key is listed for this game, in any of its lists.
static func is_listed(game: int, key: String) -> bool:
	return Part.values().any(func(part: int) -> bool: return keys(game, part).has(key))
