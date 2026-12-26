## The phone's side of the party: the name it says, what it asks, the look it wishes, and the host's last words on the
## party and the looks. The client sends and receives. A name is never logged.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const Codec := preload("res://scripts/join/codec.gd")
const Checks := preload("res://scripts/join/party_checks.gd")
const Names := preload("res://scripts/party/party_names.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

const LOOK_VERSION := 1
const COLOR_KEY := "color"
const HAT_KEY := "hat"

## Where the wished look outlives the app; tests replace it, so none touches the player's file.
static var default_look_path := "user://party_look.json"

## The host's last word on the party; null before the first one since the welcome.
var last: Message
## The host's last looks; null before the first one since the welcome.
var looks: Message
## The host's last word on this player's lot; null while it has said nothing, which means nothing won.
var lot: Message
## The name in its wire form; empty while the player has none.
var wire_name := ""
## The caller said there is no name, so the host, which may still hold an old one, is told the number name.
var cleared := false
## The wish as it is sent; null when there is none, or before the file is first read.
var _wished: Message


## An empty or blank name is none. False for a name the rules refuse, which changes nothing.
func rename(text: String) -> bool:
	var none := text.lstrip(" ").rstrip(" ") == ""
	var wire := Names.to_wire(text)
	if wire == "" and not none:
		return false
	cleared = none
	wire_name = wire
	return true


## Forgets what the host said; it says it anew after every welcome.
func forget() -> void:
	last = null
	looks = null
	lot = null


## A party, looks or lot message from the host.
func keep(message: Message) -> void:
	match message.type:
		Message.LOOKS:
			looks = message
		Message.LOT:
			lot = message
		_:
			last = message


## What follows every welcome, through `send`: the name and the wished look, each only when there is one. `number_name`
## is the seat's, in its wire form, and stands for a cleared name. The file is read here and not in _init, so a client
## built before the tests swap the path does not read the player's file.
func welcomed(send: Callable, number_name: String) -> void:
	forget()
	var said := number_name if cleared else wire_name
	if said != "":
		send.call(Message.hello(said))
	if _wished == null:
		_wished = saved_look()
	if _wished != null:
		send.call(_wished)


## The wish kept on this device; null when there is none that can be read.
static func saved_look() -> Message:
	var held := SavedJson.read(default_look_path, LOOK_VERSION)
	return _look(held.get(COLOR_KEY), held.get(HAT_KEY))


## Keeps the wish, sends it through `send` when one is given, and saves it. ERR_INVALID_PARAMETER for a wish the host
## could not read, which changes nothing; else the saving's result.
func wish(color: int, hat: String, send: Callable, _animal := "", _face := "") -> Error:
	var message := _look(color, hat)
	if message == null:
		return ERR_INVALID_PARAMETER
	_wished = message
	if send.is_valid():
		send.call(message)
	return SavedJson.write(default_look_path, LOOK_VERSION, {COLOR_KEY: color, HAT_KEY: hat})


## Null unless both pass the codec's own checks.
static func _look(color: Variant, hat: Variant) -> Message:
	if not Checks.is_valid(COLOR_KEY, color) or not Checks.is_valid(HAT_KEY, hat):
		return null
	var color_number: int = color
	var hat_name: String = hat
	return Message.look(color_number, hat_name)


## Null for an ask the host could not read: it would take that for a bad message and drop the player.
static func ask(what: String, turn: int) -> Message:
	if not Message.WHATS.has(what) or turn < 0 or turn > Codec.MAX_COUNT:
		return null
	return Message.ask(what, turn)
