## The wish kept on this device: where the player's look is read from and written to. The title reads it, so this file
## brings in no codec, no party checks and no join layer.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

const VERSION := 1
const COLOR_KEY := "color"
const HAT_KEY := "hat"
const ANIMAL_KEY := "animal"
const FACE_KEY := "face"

## Where the wished look outlives the app; tests replace it, so none touches the player's file.
static var path := "user://party_look.json"


## The wish kept on this device; null when there is none with a color that can be read. An older or damaged file's
## other parts fall back one by one (PlayerLook.read).
static func read() -> Message:
	var held := SavedJson.read(path, VERSION)
	var color: Variant = held.get(COLOR_KEY)
	if not PlayerLook.is_color(color):
		return null
	var number: float = color
	return Message.look(PlayerLook.read(int(number), held.get(HAT_KEY), held.get(ANIMAL_KEY), held.get(FACE_KEY)))


## Saves the wish as the file's keys; the saving's result. The animal and face are the look's own, as it was made.
static func write(color: int, hat: String, look: PlayerLook) -> Error:
	return SavedJson.write(path, VERSION,
		{COLOR_KEY: color, HAT_KEY: hat, ANIMAL_KEY: look.animal, FACE_KEY: look.face})
