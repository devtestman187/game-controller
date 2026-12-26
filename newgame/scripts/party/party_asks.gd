## Who may ask the party for what, and when. The actor is known from the connection alone: a player number, or
## Party.SCREEN, which is no player and may do whatever the leader may.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")

enum What { READY, UNREADY, START, NEXT, PAUSE, GO_ON, SKIP, END, AGAIN, FRESH, PICK_0, PICK_1, PICK_2, PICK_3 }


## Does what was asked if the asker saw the current turn and may ask it; true when done.
static func take(party: Party, actor: int, what: What, turn: int) -> bool:
	if turn != party.turn or not allowed(party, actor, what):
		return false
	# The one request the party may still let pass: the reward and the goal take no press in their first moment.
	if what == What.NEXT:
		return party.take_next()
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
	match what:
		What.READY, What.UNREADY:
			return not screen and party.phase == Party.Phase.LOBBY
		What.START:
			# The big screen does not wait for anybody to be ready.
			return leads and party.phase == Party.Phase.LOBBY and party.anyone_here() \
					and (screen or party.everyone_ready())
		What.NEXT:
			var waiting := [Party.Phase.GOAL, Party.Phase.RESULTS, Party.Phase.REWARD, Party.Phase.BOARD].has(party.phase)
			return leads and waiting and not party.paused
		What.PAUSE:
			return under_way and not party.paused
		What.GO_ON:
			return party.paused and (leads or actor == party.paused_by)
		What.SKIP:
			return leads and (party.phase == Party.Phase.CARD or party.phase == Party.Phase.GAME)
		What.END:
			return leads and under_way
		What.AGAIN:
			return leads and party.phase == Party.Phase.END and party.anyone_here()
		What.FRESH:
			return leads and party.phase == Party.Phase.END
	# The picks (PICK_0 to PICK_3) are refused: there is no phase to pick in yet.
	return false


static func _apply(party: Party, actor: int, what: What) -> void:
	match what:
		What.READY, What.UNREADY:
			party.set_ready(actor, what == What.READY)
		What.START, What.AGAIN:
			party.start()
		What.PAUSE:
			party.pause(actor)
		What.GO_ON:
			party.go_on()
		What.SKIP:
			party.skip()
		What.END:
			party.end_party()
		What.FRESH:
			party.fresh()
