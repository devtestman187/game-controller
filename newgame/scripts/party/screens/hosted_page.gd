## A page of the big screen about the party it hosts. It hears each picture of its host from _listen_to, called in its
## show_host, until it leaves the tree; no page connects itself to the host.
## The order in one picture: the lobby, where it opened together with its host; then the shell (party_page.gd), which
## opens and closes the pages of the phase and lets their time pass; then every other page that still stands, in the
## order they came, the lobby too where the question about a saved party came before it. A page opened in this picture
## is shown by its show_host and hears the next one.
extends Control

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Fresh := preload("res://scripts/party/screens/fresh_guard.gd")

## Set before show_host: whether a finger can press this screen. A TV has no finger.
var finger := false
## Set while Pause is over the page; what that means is the page's own (_cover).
var covered := false:
	set(value):
		if covered != value:
			covered = value
			_cover()

## Null until show_host and once the page has left.
var _host: HostPage


## Shows what the party is now; each page has its own.
func refresh() -> void:
	pass


## How long the page takes no press once it is in front (front_watch.gd).
func fresh_s() -> float:
	return Fresh.FRESH_S


func _listen_to(host: HostPage) -> void:
	_host = host
	host.stepped.connect(_hear)


func _hear() -> void:
	# The picture that closed this page still calls it: the signal's list was taken before it left.
	if _host != null:
		_on_step()


## One picture of the host.
func _on_step() -> void:
	refresh()


## Pause came over the page or went: what waited meanwhile shows at once.
func _cover() -> void:
	refresh()


## A page with an _exit_tree of its own ends it with super().
func _exit_tree() -> void:
	if _host != null:
		_host.stepped.disconnect(_hear)
		_host = null
