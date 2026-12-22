## The 4-digit code on the host's screen. 5 wrong ones in a row make a new code, so it cannot be guessed by trying.
extends RefCounted

const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")

const MAX_WRONG := 5
const CODES := 10000
## The largest multiple of CODES that two random bytes can stay under; a higher draw would favor the low codes.
const FAIR_DRAWS := 60000

var value := ""
var _wrong := 0
## Called with a byte count, returns that many random bytes.
var _random: Callable


func _init(random: Callable) -> void:
	_random = random
	_renew()


## Empty when the guess is right, else the reason to refuse it with.
func judge(guess: String) -> String:
	if guess == value:
		_wrong = 0
		return ""
	_wrong += 1
	if _wrong < MAX_WRONG:
		return Message.WRONG_CODE
	_wrong = 0
	_renew()
	return Message.TOO_MANY_ATTEMPTS


## Never the code it replaces.
func _renew() -> void:
	var old := value
	while value == old:
		var bytes: PackedByteArray = _random.call(2)
		var drawn := (bytes[0] << 8) | bytes[1]
		if drawn < FAIR_DRAWS:
			value = str(drawn % CODES).pad_zeros(Codec.CODE_DIGITS)
