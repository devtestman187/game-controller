## Every firework rocket is heard as it leaves: the three shows' sounds against the pictures' times.
extends "res://tests/case.gd"

const Ear := preload("res://scripts/party/screens/rocket_ear.gd")

## [kind, when it was heard on the show's clock]
var _heard: Array[Array] = []
var _now := 0.0
var _ear := Ear.new(func(kind: StringName) -> void: _heard.append([String(kind), _now]))

# A burst opens at 2.1, 2.72 and 3.34 s and its rocket climbs 0.62 s, so they leave at 1.48, 2.1 and 2.72.
const VOLLEY: Array[Array] = [["firework", 1.48], ["firework_crackle", 2.1], ["firework_rain", 2.72]]
# The party's end opens at 0.6, 1.0, 1.9, 3.1, 3.5 and (four together) 4.5 s after a climb of 0.6 s.
const PARTY: Array[Array] = [["firework", 0.0], ["firework", 0.4], ["firework", 1.3], ["firework", 2.5],
	["firework", 2.9], ["firework_finale", 3.9]]


# Draws the show `name` from `from_s` to `to_s`, a picture every `step_s`.
func _draw(name: String, from_s: float, to_s: float, step_s: float) -> void:
	var count := int(ceil((to_s - from_s) / step_s))
	for i in count + 1:
		_now = from_s + i * step_s
		_ear.call(name, 1, _now)


func _matches(wanted: Array[Array], step_s: float, what: String) -> void:
	eq(_heard.map(func(entry: Array) -> String: return entry[0]),
		wanted.map(func(entry: Array) -> String: return entry[0]), "%s: kinds" % what)
	for i in mini(wanted.size(), _heard.size()):
		var late: float = _heard[i][1] - wanted[i][1]
		check(late > -0.001 and late < step_s + 0.001, "%s rocket %d: %f s after it left" % [what, i, late])


func test_each_show_is_heard_rocket_by_rocket_at_60_and_30_pictures() -> void:
	for rate: int in [60, 30]:
		for row: Array in [["podium", 0.0, VOLLEY], ["shape", 0.0, VOLLEY], ["party_end", -0.5, PARTY]]:
			_ear.forget()
			_heard.clear()
			_draw(row[0], row[1], 6.0, 1.0 / rate)
			_matches(row[2], 1.0 / rate, "%s at %d" % [row[0], rate])


func test_a_picture_that_stands_in_a_pause_starts_nothing_more() -> void:
	_draw("party_end", 0.0, 0.5, 0.1)
	for i in 100:
		_ear.party_end(1, 0.5)
	eq(_heard.size(), 2, "0.0 and 0.4 s")
	_draw("party_end", 0.6, 1.3, 0.1)
	eq(_heard.size(), 3, "then the one at 1.3")


func test_a_stall_of_a_second_starts_one_late_sound() -> void:
	# From 2.4 to 3.4 s the rockets at 2.5 and 2.9 leave unseen.
	_draw("party_end", 0.0, 2.4, 0.1)
	_heard.clear()
	_now = 3.4
	_ear.party_end(1, _now)
	eq(_heard.size(), 1, "one, not two at once")
	_draw("party_end", 3.5, 6.0, 0.1)
	eq(_heard.size(), 2, "then the finale, once")
	# From 1.6 to 2.8 s the crackle at 2.1 and the rain at 2.72 leave unseen: the later one is heard.
	_draw("shape", 0.0, 1.6, 0.1)
	_heard.clear()
	_ear.shape(1, 2.8)
	eq(_heard.map(func(entry: Array) -> String: return entry[0]), ["firework_rain"], "the latest of the two")


func test_a_show_opened_late_catches_nothing_up() -> void:
	# At 2.5 s the podium's three have all left at 1.48, 2.1 and 2.72 except the last.
	_draw("podium", 2.5, 6.0, 0.1)
	eq(_heard.map(func(entry: Array) -> String: return entry[0]), ["firework_rain"], "only what still leaves")
	_heard.clear()
	_ear.forget()
	_draw("party_end", 4.5, 6.0, 0.1)
	eq(_heard.size(), 0, "all have left")


func test_a_page_that_comes_back_hears_nothing_twice_and_nothing_missed() -> void:
	_draw("shape", 0.0, 1.6, 0.1)
	_ear.shape_unseen()
	_draw("shape", 2.4, 2.5, 0.1)
	eq(_heard.size(), 1, "the one at 2.1 left while it was away")
	_ear.shape_unseen()
	_draw("shape", 0.0, 1.6, 0.1)
	eq(_heard.size(), 1, "the picture starts over: not heard again")


func test_the_next_party_s_end_is_heard_again() -> void:
	_draw("party_end", 0.0, 6.0, 0.1)
	_ear.end_over()
	_draw("party_end", 0.0, 6.0, 0.1)
	eq(_heard.size(), 12, "six and six")
