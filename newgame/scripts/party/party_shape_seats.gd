## The phones of a Shape Race as hands: one reader of inputs (hand_input.gd) for each seat, made when a phone joins
## there and a new one for each new connection, and kept from game to game. It turns what was heard into the
## controls of one step.
extends RefCounted

const HandInput := preload("res://scripts/join/hand_input.gd")
const Message := preload("res://scripts/join/message.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")


class Phone:
	var number: int
	var input := HandInput.new()


var _phones: Dictionary[int, Phone] = {}


## A phone is at this seat, new or back. `under_way`: a match is running.
func came(seat: int, number: int, _under_way: bool) -> void:
	var phone := Phone.new()
	phone.number = number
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


func hear(_seat: int, _message: Message) -> void:
	pass


func pass_time(_delta_ms: int) -> void:
	pass


## What was pressed until now is for no game.
func drain() -> void:
	pass


## grab_down: the board still has the Grab of the step before down.
func controls(_number: int, _grab_down: bool) -> Controls:
	return Controls.new()
