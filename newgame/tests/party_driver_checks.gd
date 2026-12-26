## What the party driver holds a party to without touching it: the ways on, tried on a copy, and the plan's reward rule
## written out apart from the game's. A fault is a line of text, "" or none where all is well.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")

const CARD_MS := 3000
## The 0.5 s in which the sides' page takes no press.
const TEAMS_FRESH_MS := 500
## The plan's 8 s of a reward.
const REWARD_MS := 8000
## Rounds of presses from the here players alone that a party needs to reach its end; about 7 games at a few presses each, with room.
const ALONE_ROUNDS := 200
## The lobby drops a player who has been away this long (the game's LOBBY_AWAY_MS, written out again). An away player who
## is not ready blocks Start until then; only time passing gets rid of them, nobody is brought back.
const LOBBY_WAIT_MS := 30000


## A copy to try things on without touching the party. Its reward takes a press at once.
static func copy(party: Party) -> Party:
	var twin_party := Party.new(party.kinds, RandomNumberGenerator.new())
	for field: String in ["phase", "paused", "paused_by", "turn", "length", "games_played", "highest_number", "card_ms",
			"reward_length_ms", "reward_ms"]:
		twin_party.set(field, party.get(field))
	for p in party.players:
		var twin := Player.new()
		for field: String in ["number", "seat", "points", "here", "ready", "away_ms"]:
			twin.set(field, p.get(field))
		twin_party.players.append(twin)
	return twin_party


## With nobody here, time moves no phase and no player's request is taken.
static func nobody_faults(party: Party) -> Array[String]:
	var faults: Array[String] = []
	var still := copy(party)
	still.step(60000)
	var got := [still.phase, still.paused, still.turn, still.games_played]
	var want := [party.phase, party.paused, party.turn, party.games_played]
	if got != want:
		faults.append("after a minute with nobody here: got %s, want %s" % [got, want])
	for p in still.players:
		for what: int in Asks.What.values():
			if Asks.allowed(still, p.number, what as Asks.What):
				faults.append("ask %d allowed to a player who is away" % what)
	return faults


## Never stuck: everybody comes back and the leader asks (or the card's time passes), and the phase moves on. A reward
## also ends by its own time, with no press.
static func way_on_fault(party: Party) -> String:
	var way := _all_here(party)
	var phase := way.phase
	_press_on(way)
	if way.phase == phase or way.paused:
		return "no way on from phase %d" % phase
	if phase != Party.Phase.REWARD:
		return ""
	var waiting := _all_here(party)
	if waiting.paused:
		Asks.take(waiting, waiting.leader(), Asks.What.GO_ON, waiting.turn)
	waiting.step(REWARD_MS)
	return "" if waiting.phase != Party.Phase.REWARD else "still the reward after %d ms" % REWARD_MS


## With at least one player here and nobody brought back, only what the here players may press gets the party to its end.
static func alone_fault(party: Party) -> String:
	var alone := copy(party)
	if not alone.anyone_here():
		return ""
	for i in ALONE_ROUNDS:
		if alone.phase == Party.Phase.END:
			return ""
		_press_on(alone)
		if alone.phase == Party.Phase.LOBBY:
			alone.step(LOBBY_WAIT_MS)
	return "no end after %d rounds, phase %d" % [ALONE_ROUNDS, alone.phase]


## The plan's rewards of one game, as each reward's text by player number. A Rally: the first player not away, the car
## behind a computer car, else the cup. A Shape Race: a statue for each winner not away.
static func rewards_of(result: Result) -> Dictionary[int, String]:
	var due: Dictionary[int, String] = {}
	if result.kind == Result.Game.RALLY:
		var computer_ahead := false
		for number in result.places:
			if number == Player.COMPUTER:
				computer_ahead = true
			elif not result.away.has(number):
				due[number] = "car" if computer_ahead else "cup"
				break
		return due
	var winners: Array[int] = []
	if result.teams == Result.Teams.SIDES:
		if result.winner != Result.DRAW:
			winners.assign(result.sides[result.winner])
	elif result.finished:
		if result.teams == Result.Teams.TOGETHER:
			winners.assign(result.sides[0])
		else:
			winners.assign(result.places)
	for number in winners:
		if not result.away.has(number):
			due[number] = "statue:" + result.puzzle
	return due


static func _all_here(party: Party) -> Party:
	var way := copy(party)
	for p in way.players:
		way.set_here(p.number, true)
	if way.players.is_empty():
		way.join(1, way.highest_number + 1)
	return way


## One round of the presses that move a party on. The leader is the first player here, so the leader's presses
## are always allowed; the players' READY presses are allowed only to those who are here.
static func _press_on(way: Party) -> void:
	var lead := way.leader()
	if way.paused:
		Asks.take(way, lead, Asks.What.GO_ON, way.turn)
	match way.phase:
		Party.Phase.LOBBY:
			for p in way.players:
				Asks.take(way, p.number, Asks.What.READY, way.turn)
			Asks.take(way, lead, Asks.What.START, way.turn)
		Party.Phase.TEAMS:
			# Past the page's first moment, which ends it with one player here; else the leader's Start.
			way.step(TEAMS_FRESH_MS)
			if way.phase == Party.Phase.TEAMS:
				Asks.take(way, lead, Asks.What.START, way.turn)
		Party.Phase.CARD:
			way.step(CARD_MS)
		Party.Phase.GAME:
			Asks.take(way, lead, Asks.What.SKIP, way.turn)
		Party.Phase.END:
			Asks.take(way, lead, Asks.What.AGAIN, way.turn)
		_:
			Asks.take(way, lead, Asks.What.NEXT, way.turn)
