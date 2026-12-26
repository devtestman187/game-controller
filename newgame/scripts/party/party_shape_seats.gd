## The phones of a Shape Race as hands: one reader of inputs (hand_input.gd) for each seat, a new one for each new
## connection and for each game. It turns what was heard into the controls of one step.
extends RefCounted

const HandInput := preload("res://scripts/join/hand_input.gd")
const Message := preload("res://scripts/join/message.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")

## A phone not heard for this long has let go of the stick and the buttons; it says what stays every 100 ms.
const SILENCE_MS := 500


class Phone:
	var number: int
	var input := HandInput.new()
	var quiet_ms := 0
	## Taps of Grab not yet given to the board.
	var taps := 0
	## It came back in a match: a Grab already down then takes nothing until it was let go.
	var stale := false


var _phones: Dictionary[int, Phone] = {}


## A phone is at this seat, new or back. `under_way`: a match is running.
func came(seat: int, number: int, under_way: bool) -> void:
	var phone := Phone.new()
	phone.number = number
	phone.stale = under_way
	_phones[seat] = phone


func gone(seat: int) -> void:
	_phones.erase(seat)


## The seat of the player of this number, 0 when no phone of theirs is here.
func seat_of(number: int) -> int:
	for seat: int in _phones:
		if _phones[seat].number == number:
			return seat
	return 0


## 0 for an empty seat.
func number_at(seat: int) -> int:
	var phone: Phone = _phones.get(seat)
	return 0 if phone == null else phone.number


func hear(seat: int, message: Message) -> void:
	var phone: Phone = _phones.get(seat)
	if phone == null:
		return
	phone.quiet_ms = 0
	phone.input.hear(message.x, message.y, message.buttons)
	if phone.stale:
		phone.input.take_taps()
		phone.stale = HandInput.held_in(message.buttons) & HandInput.GRAB != 0


func pass_time(delta_ms: int) -> void:
	for phone: Phone in _phones.values():
		phone.quiet_ms += delta_ms


## A new game: a phone's page for it counts its taps from 0 again, so every seat gets a new reader.
func renew() -> void:
	for phone: Phone in _phones.values():
		phone.input = HandInput.new()
		phone.taps = 0


## What was pressed until now is for no game.
func drain() -> void:
	for phone: Phone in _phones.values():
		phone.input.take_held()
		phone.input.take_taps()
		phone.taps = 0


## The controls of this player's hand for one step; none while their phone is gone. The board acts when Grab goes
## down, so each tap is given as one step down and one up. grab_down: the board still has Grab down.
func controls(number: int, grab_down: bool) -> Controls:
	var out := Controls.new()
	var phone: Phone = _phones.get(seat_of(number))
	if phone == null:
		return out
	var held := phone.input.take_held()
	phone.taps += phone.input.take_taps()
	if phone.quiet_ms < SILENCE_MS:
		out.move = Vector2(phone.input.x, phone.input.y)
		out.turn_buttons = int(held & HandInput.TURN_RIGHT != 0) - int(held & HandInput.TURN_LEFT != 0)
	if phone.taps > 0 and not grab_down:
		phone.taps -= 1
		out.grab = true
	return out
