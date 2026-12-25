## Who is away, from real phones over the real link: a dropped phone shows until it is back.
extends "res://tests/party_link_case.gd"

const Away := preload("res://scripts/party/screens/away_heads.gd")


func _lines(view: Away) -> Array[String]:
	var out: Array[String] = []
	for chip in view.get_children():
		if (chip as Control).visible:
			out.append((chip.find_child("AwayName", true, false) as Label).text)
	return out


func test_a_phone_that_drops_shows_as_away_until_it_is_back() -> void:
	var view := Away.new()
	tree.root.add_child(view)
	view.lay_out(Rect2(0, 0, 1920, 1080), 1080.0)
	open_party_of(["Ada", "Ben"])
	view.show_players(hosting.party.players)
	eq(_lines(view), [] as Array[String], "both phones in")
	phones[1].close()
	check(until(func() -> bool: return not hosting.party.player(2).here), "the host saw it go")
	view.show_players(hosting.party.players)
	eq(_lines(view), ["Ben is away"] as Array[String], "dropped")
	rejoin(phones[1])
	settle()
	view.show_players(hosting.party.players)
	eq(_lines(view), [] as Array[String], "back")
	tree.root.remove_child(view)
	view.free()
