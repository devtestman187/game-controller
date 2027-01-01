## Who may ask the party for what, and when. The actor is known from the connection alone: a player number, or
## Party.SCREEN, which is no player and may do whatever the leader may.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")

enum What { READY, UNREADY, START, NEXT, PAUSE, GO_ON, SKIP, END, AGAIN, FRESH, PICK_0, PICK_1, PICK_2, PICK_3 }


## What the page on which sides are picked asks for.
const ON_TEAMS_PAGE: Array[What] = [What.READY, What.UNREADY, What.START, What.PICK_0, What.PICK_1]


## Does what was asked if the asker saw the current turn and may ask it; true when done.
static func take(party: Party, actor: int, what: What, turn: int) -> bool:
	if turn != party.turn or not allowed(party, actor, what):
		return false
	# The requests the party may still let pass: the reward, the goal and the sides' page take no press in their first
	# moment. Pause, "Skip game" and "End party" are no press on the sides' page.
	var on_teams := party.phase == Party.Phase.TEAMS and what in ON_TEAMS_PAGE
	if (what == What.NEXT or on_teams) and not party.take_press(actor):
		return false
	_apply(party, actor, what)
	return true


static func allowed(party: Party, actor: int, what: What) -> bool:
	var screen := actor == Party.SCREEN
	var asker: Player = party.player(actor)
	if not screen and (asker == null or not asker.here):
		return false
	var leads := screen or actor == party.leader()
	# A phase in which a party is under way.
	var under_way := party.phase != Party.Phase.LOBBY and party.phase != Party.Phase.END
	var picking := party.phase == Party.Phase.TEAMS and not party.paused
	match what:
		What.READY, What.UNREADY:
			return not screen and (party.phase == Party.Phase.LOBBY or picking)
		What.START:
			# The big screen does not wait for anybody to be ready, and on the sides' page the leader does not either.
			var lobby := party.phase == Party.Phase.LOBBY and (screen or party.everyone_ready())
			return leads and party.anyone_here() and (lobby or picking)
		What.PICK_0, What.PICK_1:
			return not screen and picking
		What.NEXT:
			var waiting := [Party.Phase.GOAL, Party.Phase.RESULTS, Party.Phase.REWARD, Party.Phase.BOARD].has(party.phase)
			return leads and waiting and not party.paused
		What.PAUSE:
			return under_way and not party.paused
		What.GO_ON:
			return party.paused and (leads or actor == party.paused_by)
		What.SKIP:
			return leads and party.phase in [Party.Phase.TEAMS, Party.Phase.CARD, Party.Phase.GAME]
		What.END:
			return leads and under_way
		What.AGAIN:
			return leads and party.phase == Party.Phase.END and party.anyone_here()
		What.FRESH:
			return leads and party.phase == Party.Phase.END
	# PICK_2 and PICK_3 are refused: there are two sides.
	return false


## Whether take() would begin a party by this: a Start in the lobby or a Play again.
static func begins_party(party: Party, actor: int, what: What, turn: int) -> bool:
	var begins := what == What.AGAIN or (what == What.START and party.phase == Party.Phase.LOBBY)
	return begins and turn == party.turn and allowed(party, actor, what)


static func _apply(party: Party, actor: int, what: What) -> void:
	match what:
		What.READY, What.UNREADY:
			party.set_ready(actor, what == What.READY)
		What.START when party.phase == Party.Phase.TEAMS:
			party.next_step()
		What.START, What.AGAIN:
			party.start()
		What.PICK_0, What.PICK_1:
			party.pick(actor, what - What.PICK_0)
		What.NEXT:
			party.next_step()
		What.PAUSE:
			party.pause(actor)
		What.GO_ON:
			party.go_on()
		What.SKIP:
			# A game that is over counts: skipping only cuts its ending short.
			if not party.count_ending():
				party.skip()
		What.END:
			party.count_ending()
			party.end_party()
		What.FRESH:
			party.fresh()
