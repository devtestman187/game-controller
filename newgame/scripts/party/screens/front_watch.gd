## Which page of the shell a press would land on, and whether the press counts yet: one that has just come up takes none
## for a moment. Each gate says which of its own pages is in front; none is on a running game, where every press
## counts, nor on a joining phone's pages, which keep their own watch.
extends RefCounted

const Fresh := preload("res://scripts/party/screens/fresh_guard.gd")
const HostedPage := preload("res://scripts/party/screens/hosted_page.gd")

## Asked in this order, each for a Control or null: first what may stand over a game.
var _over_game: Array[Callable] = []
var _others: Array[Callable] = []
## Whether a game is on the screen: its pictures have no time to spare, so the others are not asked then.
var _playing: Callable
var _fresh := Fresh.new()


func _init(over_game: Array[Callable], playing: Callable, others: Array[Callable]) -> void:
	_over_game = over_game
	_playing = playing
	_others = others


func front() -> Control:
	var page := _seen(_over_game)
	if page != null or _playing.call():
		return page
	return _seen(_others)


static func _seen(asked: Array[Callable]) -> Control:
	for ask in asked:
		var page: Control = ask.call()
		if page != null and page.is_visible_in_tree():
			return page
	return null


## Lets the page's wait pass, and sees a page that came since.
func step(delta_s: float) -> void:
	_fresh.step(delta_s)
	_look()


## For a press that is no input event (the system's Back): whether it is to do nothing.
func press() -> bool:
	_look()
	return _fresh.press()


## Whether this event is a press that is to do nothing. Only a press looks for the page in front.
func swallows(event: InputEvent) -> bool:
	return Fresh.is_press(event) and press()


func _look() -> void:
	var page := front()
	var hosted := page as HostedPage
	_fresh.see(page, Fresh.FRESH_S if hosted == null else hosted.fresh_s())
