## The Rally's ending is built in pieces short enough to hide in a picture, only for who can stand on it.
extends "res://tests/case.gd"

const Ahead := preload("res://scripts/race/race_podium_ahead.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const TownToy := preload("res://scripts/town/town_toy.gd")
const DollHead := preload("res://scripts/toys/doll_head.gd")

## The longest a piece may take on this PC; a TV is several times as slow.
const PIECE_LIMIT_MS := 2.5


func _session(count: int) -> RaceSession:
	var animals: Array[String] = ["bear", "cat", "bunny", "dino"]
	var players: Array[RacePlayer] = []
	for i in count:
		# Angels with a party hat: the most pieces a toy has.
		players.append(RacePlayer.new("s%d" % i, i, "party", animals[i], "angel"))
	var options := Options.new()
	options.track_id = "loop_b"
	return RaceSession.new(options, 1, players)


func _view(session: RaceSession) -> PartyView:
	var view := PartyView.new()
	await mount(view, Vector2i(1280, 720))
	view.show_session(session)
	return view


# The time of each piece of one ending built from nothing but what a race keeps.
func _times(view: PartyView, camera_parent: Node, session: RaceSession) -> Array[float]:
	TownToy.forget()
	DollHead.forget()
	var ahead := Ahead.new(camera_parent, view, session, 30.0)
	var took: Array[float] = []
	while ahead.left() > 0:
		var began := Time.get_ticks_usec()
		ahead.step()
		took.append((Time.get_ticks_usec() - began) / 1000.0)
	ahead.drop()
	return took


func test_no_piece_of_the_ending_takes_longer_than_a_picture_can_hide() -> void:
	var session := _session(4)
	var view: PartyView = await _view(session)
	var parent := Node.new()
	await mount(parent, Vector2i(64, 64))
	_times(view, parent, session)
	var best := await smallest(_times.bind(view, parent, session), PIECE_LIMIT_MS)
	var longest: float = best.max()
	check(longest <= PIECE_LIMIT_MS, "piece %d of %d took %.2f ms" % [best.find(longest), best.size(), longest])
