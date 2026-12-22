## Slows one address that guesses codes, so the others can join meanwhile, and then all addresses together, since one
## guesser can have many. Time comes in with each call.
##
## One address: after each 3 wrong codes a wait of 5 s, then 10, 20, 40 and from then on 60. Only a right code starts
## it over; time does not.
##
## All together: 30 wrong codes at once, then one more each 10 s, and this shared wait is never longer than 10 s. A
## family of 8 with 3 slips each is 24. A guesser gets 6 codes a minute, 390 in the first hour; the code changes after
## 5 wrong ones, so each code sees 5 of 10000, and the chance of getting in is 1 - (1 - 5/10000)^(390/5) = about 4% an
## hour.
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
## Wrong codes from all addresses that may come at once: 8 people with 3 slips each, and 6 to spare.
const ALL_WRONG_AT_ONCE := 30
## After those, one more for each of these: also the longest a person with the right code is told to wait.
const ALL_EACH_MS := 10000

## In the order of their last wrong code, the oldest first.
var _guessers: Dictionary[String, Guesser] = {}
## When the wrong codes of all addresses are paid off, each costing ALL_EACH_MS.
var _all_paid_ms := 0


## True while codes from this address are not to be looked at.
func waits(address: String, now_ms: int) -> bool:
	if _all_paid_ms - now_ms > (ALL_WRONG_AT_ONCE - 1) * ALL_EACH_MS:
		return true
	return _guessers.has(address) and now_ms < _guessers[address].until_ms


func wrong(address: String, now_ms: int) -> void:
	_all_paid_ms = maxi(_all_paid_ms, now_ms) + ALL_EACH_MS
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
