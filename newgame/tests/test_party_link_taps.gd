## 200 seeded random taps on every button, from two phones and the big screen, each tapped twice in the same turn as a
## quick finger does: no game is skipped over or counted twice, and the party can always be played on.
extends "res://tests/party_link_case.gd"

const TAPS := 200
## Fixes the taps. One with which every button does something at least once, which the test checks.
const SEED := 1
## Buttons in the order of Asks.What, each as often as it is tapped: SKIP, END and PAUSE seldom, so that parties get
## far.
const WEIGHTS: Array[int] = [8, 6, 5, 8, 3, 6, 4, 2, 5, 5]
## One tap in this many is made in the turn before the current one, as a slow finger's is.
const STALE_ONE_IN := 6
## One tap in this many that finds a running game lets the race finish.
const FINISH_ONE_IN := 2
## After one tap in this many, nobody taps for longer than the card's 3 s.
const REST_ONE_IN := 5
const REST_PICTURES := 35

## The phases a tap and the time after it may lead to, by the phase before (names of Message.PARTY_PHASES). The card
## runs out by itself and a race ends by itself; go on in the same picture does not change the phase.
const MAY_FOLLOW := {
	"lobby": ["lobby", "goal"],
	"goal": ["goal", "card", "end"],
	"card": ["card", "game", "board", "end"],
	"game": ["game", "results", "board", "end"],
	"results": ["results", "reward", "board", "end"],
	"reward": ["reward", "board", "end"],
	"board": ["board", "card", "end"],
	"end": ["end", "goal", "lobby"],
}

var _rng := RandomNumberGenerator.new()
## The game number of the last card shown, from 1.
var _card_game := 0
## How often each button did something.
var _worked: Dictionary[String, int] = {}
var _finished := 0
## The turn and the ready flags as the ask now being heard found them.
var _found: Array = []


func _phase_name() -> String:
	return Message.PARTY_PHASES[hosting.party.phase]


func _pick() -> String:
	var total := 0
	for weight in WEIGHTS:
		total += weight
	var at := _rng.randi_range(0, total - 1)
	for i in WEIGHTS.size():
		at -= WEIGHTS[i]
		if at < 0:
			return Message.WHATS[i]
	return ""


# One button, twice in one turn, from a phone or (number 2) the big screen.
func _tap_twice() -> String:
	var who := _rng.randi_range(0, phones.size())
	var what := _pick()
	var shown: int = phones[who].party().turn if who < phones.size() else hosting.party.turn
	var turn := maxi(0, shown - (1 if _rng.randi_range(1, STALE_ONE_IN) == 1 else 0))
	for i in 2:
		if who < phones.size():
			phones[who].ask(what, turn)
			# Sent off now, so that the next picture of the host hears it.
			phones[who].step(0)
		else:
			_find()
			hosting.ask(Message.WHATS.find(what) as Asks.What, turn)
			_note(what)
	return what


# A button counts only for what its own ask did: the card running out in the same picture is not the button's doing.
# So a phone's ask is looked at just before and just after the host hears it.
func _watch_asks() -> void:
	server.player_asked.disconnect(hosting._on_asked)
	var before := func(_player: int, _what: String, _turn: int) -> void: _find()
	var after := func(_player: int, what: String, _turn: int) -> void: _note(what)
	for heard: Callable in [before, hosting._on_asked, after]:
		server.player_asked.connect(heard)


func _find() -> void:
	_found = [hosting.party.turn, _ready_flags()]


func _note(what: String) -> void:
	if hosting.party.turn != _found[0] or _ready_flags() != _found[1]:
		_worked[what] = _worked.get(what, 0) + 1


func _check_step(what: String, before: Array, at: int) -> void:
	var from: String = before[0]
	var turn: int = before[1]
	var played: int = before[2]
	var now := _phase_name()
	var label := "tap %d, %s: %s to %s" % [at, what, from, now]
	var may_follow: Array = MAY_FOLLOW[from]
	check(may_follow.has(now), label)
	# The double tap counts once. The card running out and the race ending are turns of their own.
	var own := 1 if now != from and (now == "game" or now == "results") else 0
	var most := 1 + own if what != "ready" and what != "unready" else own
	check(hosting.party.turn - turn <= most, label + ": turn %d to %d" % [turn, hosting.party.turn])
	if now == "card" and from != "card":
		if from == "board":
			eq(hosting.party.games_played + 1, _card_game + 1, label + ": the next game")
		else:
			eq(hosting.party.games_played, 0, label + ": the first game")
		_card_game = hosting.party.games_played + 1
	elif now != "lobby" and from != "lobby" and not (from == "end" and now == "goal"):
		var more := hosting.party.games_played - played
		check(more == 0 or (more == 1 and now != from), label + ": %d games more" % more)


func _ready_flags() -> Array[bool]:
	var flags: Array[bool] = []
	for player in hosting.party.players:
		flags.append(player.ready)
	return flags


func _before() -> Array:
	return [_phase_name(), hosting.party.turn, hosting.party.games_played]


# From wherever the taps left it, the big screen plays on to a new lobby and a new game.
func _not_stuck() -> void:
	if hosting.party.paused:
		check(screen(Asks.What.GO_ON), "go on")
	if hosting.party.phase != Party.Phase.LOBBY:
		if hosting.party.phase != Party.Phase.END:
			check(screen(Asks.What.END), "end")
		check(screen(Asks.What.FRESH), "new party")
	settle()
	to_game()
	check(pictures_to(Party.Phase.RESULTS), "a game finishes")


func test_200_random_taps_never_skip_a_game_or_stick() -> void:
	_rng.seed = SEED
	open_party_of(["Ada", "Ben"])
	_watch_asks()
	for at in TAPS:
		var before := _before()
		var what := _tap_twice()
		settle(1)
		_check_step(what, before, at)
		if _rng.randi_range(1, REST_ONE_IN) == 1:
			before = _before()
			settle(REST_PICTURES)
			_check_step("rest", before, at)
		var running := hosting.party.phase == Party.Phase.GAME and not hosting.party.paused
		if running and _rng.randi_range(1, FINISH_ONE_IN) == 1:
			check(pictures_to(Party.Phase.RESULTS), "tap %d: the game finishes" % at)
			_finished += 1
			settle()
		if failures.size() > 0:
			break
	# The picks after these do nothing until there is a phase to pick in, so they are not tapped.
	for what: String in Message.WHATS.slice(0, WEIGHTS.size()):
		check(_worked.has(what), "%s did something at least once" % what)
	check(_finished >= 2, "games finished: %d" % _finished)
	_not_stuck()
