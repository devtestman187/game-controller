## The place of a hosted Shape Race on the big screen: all that such a page has to offer the shell. The page that draws
## the game is screens/shape_page.gd, which shape_gate.gd opens.
## The page reads the host's `party_host.shape` (party_shape_game.gd) and never steps or changes it. It stays under the
## results. The shell sets the first three before show_host.
extends Control

## A finger's "Pause" on the page. Back asks for it without the page.
signal pause

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Graphics := preload("res://scripts/graphics.gd")

## Whether a finger can press this screen. A TV has no finger.
var finger := false
## The picture choices.
var graphics: Graphics
## The safe area (safe_area.gd).
var safe: Variant = null
## Set while Pause is over the page.
var covered := false:
	set(value):
		if covered != value:
			covered = value
			_cover()
## The page's own "Pause", which the results' card stays below; null where it has none.
var corner: Button


## Once, in the tree and laid out.
func show_host(_host: HostPage) -> void:
	pass


## The safe area, in px.
func lay_out(_area: Rect2) -> void:
	pass


# Pause came over the page or went.
func _cover() -> void:
	pass
