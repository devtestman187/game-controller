## One game's entry of one player, as plain values: every player gets one for every game played to its points, and the
## floors of their trophy house are these entries.
extends RefCounted

const Entry := preload("res://scripts/party/party_entry.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")

## Ends the text of an entry that counted double; it follows the stars' digit, so no puzzle's id can end in it.
const DOUBLE_MARK := "x"
## Stands where the puzzle would, for a Rally.
const NO_PUZZLE := "-"

## The puzzle of a Shape Race by its id; "" for a Rally.
var puzzle := ""
## 1 to 3, never doubled: what the game was won with.
var stars := 1
## The last game's entry: its stars count twice and it is two floors.
var double := false


static func of(of_puzzle: String, of_stars: int, is_double := false) -> Entry:
	var made := Entry.new()
	made.puzzle = of_puzzle
	made.stars = of_stars
	made.double = is_double
	return made


## "lighthouse3", "-1", "rocket3x".
func text() -> String:
	return (NO_PUZZLE if puzzle == "" else puzzle) + str(stars) + (DOUBLE_MARK if double else "")


## For a text that text() wrote; the form is not checked here.
static func of_text(written: String) -> Entry:
	var body := written.trim_suffix(DOUBLE_MARK)
	var name := body.left(-1)
	return of("" if name == NO_PUZZLE else name, body.right(1).to_int(), body != written)


## One floor an entry and two golden ones for a double entry, oldest first.
static func floors(entries: Array[Entry]) -> Array[HouseFloor]:
	var out: Array[HouseFloor] = []
	for entry in entries:
		for i in (2 if entry.double else 1):
			out.append(HouseFloor.of(entry.puzzle, entry.stars, entry.double))
	return out
