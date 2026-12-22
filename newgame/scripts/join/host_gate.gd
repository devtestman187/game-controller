## Slows one address that guesses codes, so the others can join meanwhile. Time comes in with each call.
extends RefCounted

const Guesser := preload("res://scripts/join/host_guesser.gd")

## Wrong codes before a wait: room for two slips of a finger.
const WRONG_BEFORE_WAIT := 3
## Short for a person who mistyped, and each further wait is twice as long.
const FIRST_WAIT_MS := 5000
## The longest wait: still 3 tries a minute for someone who really lost their way.
const LONGEST_WAIT_MS := 60000
## Far more than the phones of a home; past it the address that guessed longest ago is forgotten.
const REMEMBERED := 64

## In the order of their last wrong code, the oldest first.
var _guessers: Dictionary[String, Guesser] = {}


## True while codes from this address are not to be looked at.
func waits(address: String, now_ms: int) -> bool:
	return _guessers.has(address) and now_ms < _guessers[address].until_ms


func wrong(address: String, now_ms: int) -> void:
	var guesser: Guesser = _guessers.get(address, Guesser.new())
	_guessers.erase(address)
	_guessers[address] = guesser
	if _guessers.size() > REMEMBERED:
		_guessers.erase(_guessers.keys()[0])
	guesser.wrong += 1
	if guesser.wrong < WRONG_BEFORE_WAIT:
		return
	guesser.wrong = 0
	guesser.wait_ms = clampi(guesser.wait_ms * 2, FIRST_WAIT_MS, LONGEST_WAIT_MS)
	guesser.until_ms = now_ms + guesser.wait_ms


func right(address: String) -> void:
	_guessers.erase(address)
