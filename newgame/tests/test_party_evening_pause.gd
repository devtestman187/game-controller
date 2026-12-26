## A pause in the moment after a game: the moment and the town stand still, the phones say who paused, and after "Keep
## playing" it goes on with the same words.
extends "res://tests/party_evening_trouble_case.gd"

## Longer than the moment's 8 s.
const HELD_PICTURES := 100
## Early in the moment, while it still moves.
const EARLY_PICTURES := 8
## The moment's own time at which the other tests look at it: past its fall, the words still up.
const SEEN_MS := MOMENT_SEEN_PICTURES * FRAME_MS
const Names := preload("res://scripts/party/party_names.gd")
const Paint := preload("res://scripts/house/house_paint.gd")
const Motion := preload("res://scripts/house/house_motion.gd")
## A corner this far from its prize's axis moves visibly when the prize turns, in mesh units.
const OFF_AXIS := 0.05


## Where everything of the big screen's town stands (a gliding camera too) and whether it shows, the clock by which
## its prizes move, which runs in engine frames, and (second entry) where one corner of each prize is by that clock.
func _picture_of_town() -> Array:
	var out: Array = [Paint.clock()]
	var view := town(big)
	check(view != null, "the town is to be seen")
	if view == null:
		return out
	out.append(_prize_offsets(view))
	for node: Node in view.find_children("*", "Node3D", true, false):
		var thing := node as Node3D
		out.append([String(thing.name), thing.transform, thing.visible])
	return out


## How far one moving corner of each prize mesh is from its rest, by the paint's clock and hop (house_motion.gd does
## the shader's sums). The nodes stand still in the moment, so this is what shows that the prizes move.
func _prize_offsets(picture_of: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for node: Node in picture_of.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh as ArrayMesh
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		var arrays := mesh.surface_get_arrays(0)
		if arrays[Mesh.ARRAY_TEX_UV2] == null or arrays[Mesh.ARRAY_CUSTOM0] == null:
			continue
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var spins: PackedByteArray = arrays[Mesh.ARRAY_CUSTOM0]
		for i in marks.size():
			var kind := Motion.kind_of(marks[i])
			var spin := Motion.unpacked(spins, i)
			if (kind == Motion.Kind.SWAY or kind == Motion.Kind.BOB) and absf(points[i].x - spin.x) > OFF_AXIS:
				out.append(Motion.offset(marks[i], points[i], spin, Paint.clock(), Paint.hop()))
				break
	return out


## Both the clock and a prize's place by it changed since `before`.
func _check_prizes_move(before: Array, what: String) -> void:
	var now := _picture_of_town()
	check(now[0] != before[0], "%s: the clock runs" % what)
	var was: Array = before[1]
	check(not was.is_empty() and now[1] != was, "%s: a prize is elsewhere" % what)


func _who_of(phone: Page) -> String:
	return phone.joining.phone.player.client.party().who


## Longer than the whole moment: nothing of it moves, and every phone names the one who paused.
func _check_held(pauser: String, at_pause: int, held: Array) -> void:
	for phone in phones:
		says(phone, "%s paused" % pauser, "paused, phone")
		eq(Names.from_wire(_who_of(phone)), pauser, "paused: who is the one who paused")
	pictures(HELD_PICTURES)
	await heard()
	eq([party().phase, party().reward_ms], [Party.Phase.REWARD, at_pause], "the moment's clock stands")
	eq(_picture_of_town(), held, "the town stands")
	check(Paint.is_still(), "the prizes are held at rest")
	check_common("paused")


func test_a_pause_in_the_moment_holds_the_town() -> void:
	await open_big()
	for wanted: String in ["Leo", "Mia"]:
		await add_phone(wanted)
	await setup_page("pause")
	await card_page("pause game 1", 1)
	await race_page("pause game 1")
	await results_page("pause game 1")
	await moment_start("pause game 1")
	var winner: int = party().rewarded[0]
	# The other phone pauses, so that a pause's name can't pass for the winner's.
	var other := phones[0] if player_of(phones[0]).number != winner else phones[1]
	var winning := phone_of(winner)
	pictures(EARLY_PICTURES)
	await heard()
	var winner_words := texts(winning)
	var other_words := texts(other)
	var early := _picture_of_town()
	pictures(EARLY_PICTURES)
	await heard()
	_check_prizes_move(early, "the prizes move before the pause")
	# A phone's system Back, which start.gd hands to the page.
	other.go_back()
	await heard()
	eq([party().paused, party().phase], [true, Party.Phase.REWARD], "paused in the moment")
	var at_pause := party().reward_ms
	var held := _picture_of_town()
	await _check_held(player_of(other).name, at_pause, held)
	await press(other, "Keep")
	eq(party().paused, false, "goes on")
	await heard()
	eq(texts(winning), winner_words, "the winner's phone says the same as before")
	eq(texts(other), other_words, "the other phone says the same as before, with the same name")
	await _goes_on(at_pause, held)


## The clock and the town run on, and the party goes to the board and the next game.
func _goes_on(at_pause: int, held: Array) -> void:
	pictures(EARLY_PICTURES)
	check(party().reward_ms > at_pause, "the moment's clock runs on")
	check(not Paint.is_still(), "the hold has ended")
	_check_prizes_move(held, "the prizes move on")
	# The new points stand on the card only late in the moment.
	while party().phase == Party.Phase.REWARD and party().reward_ms < SEEN_MS:
		tick(FRAME_MS)
	await heard()
	await check_moment("after the pause")
	await press(big, "GoOn")
	await board_page("after the pause")
	await card_page("pause game 2", 2)
