## "Play here" over the shell: the hosting of one player on this device. First the picking page, then the lobby in the
## town (alone_lobby.gd), which is built while one picks. The own toy, on the lobby and on setup, opens the picking
## page again.
extends "res://scripts/party/screens/hosting_gate.gd"

const AloneHost := preload("res://scripts/party/screens/alone_host.gd")
const AloneLobby := preload("res://scripts/party/screens/alone_lobby.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const Party := preload("res://scripts/party/party.gd")
const NameFile := preload("res://scripts/party/name_file.gd")

## Where "Done" on the picking page leads, when not to setup: the first time and from the lobby's toy.
var _picked_from_lobby := false


func open(_tv: bool) -> void:
	_open_host(AloneHost.new())
	_open_lobby(false)
	_open_picking()
	_lobby().build_ahead()


## From the name page to the picking page, from there to where it was opened from; the first time to the title. Else as
## hosting: More, setup, the lobby.
func go_back() -> bool:
	if namer != null:
		namer.go_back()
		return true
	if picking != null and more == null:
		if setup != null or _picked_from_lobby:
			_close_picking()
			return true
		_drop_picking()
	return super()


func stand_behind(covered: bool, rally: RallyPage) -> void:
	var alone: AloneHost = host
	alone.corner = null if rally == null else rally.corner
	super(covered or picking != null, rally)
	var phase: Party.Phase = alone.party_host.party.phase
	# A town that was built unseen behind the picking page is still in the tree.
	if phase == Party.Phase.CARD or phase == Party.Phase.GAME:
		town.set_backstage(false)


func lay_out(area: Rect2) -> void:
	super(area)
	if picking != null:
		picking.lay_out(area)
	if namer != null:
		namer.lay_out(area)


func _plays_alone() -> bool:
	return true


## Hidden until the picking page is done.
func _open_lobby(_tv: bool) -> void:
	town = TownGate.new()
	town.set_shown(false)
	_shell.add_child(town)
	var page := AloneLobby.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.visible = false
	page.back_chosen.connect(back_chosen.emit)
	page.start_chosen.connect(_on_start)
	page.toy_chosen.connect(_on_lobby_toy)
	page.settings_chosen.connect(settings_chosen.emit)
	page.settings_closed.connect(_on_settings_closed)
	page.town_changed.connect(town_changed.emit)
	lobby = page
	_shell.add_child(page)
	added.emit()
	page.show_host(host, town)
	page.show_toy(_alone().me().look)


func _lobby() -> AloneLobby:
	return lobby


func _open_setup() -> void:
	super()
	setup.show_toy(_alone().me().look)
	setup.toy_chosen.connect(_on_toy)


func _alone() -> PartyAlone:
	return host.party_host


func _on_toy() -> void:
	setup.visible = false
	_open_picking()


func _on_lobby_toy() -> void:
	_picked_from_lobby = true
	lobby.visible = false
	_open_picking()


## Settings keeps a new name and color set itself; the player and the lobby have to take them over.
func _on_settings_closed() -> void:
	_alone().rename(NameFile.new().saved())
	_lobby().show_toy(_alone().me().look)
	_lobby().refresh()


func _open_picking() -> void:
	picking = LookPage.new()
	picking.name = "LookPage"
	picking.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picking.picked.connect(_on_picked)
	picking.done.connect(_close_picking)
	picking.change_name.connect(_open_namer)
	_shell.add_child(picking)
	added.emit()
	picking.show_look(_alone().me().look)
	picking.show_name(_alone().me().name)
	picking.open()


func _drop_picking() -> void:
	_shell.remove_child(picking)
	picking.queue_free()
	picking = null


## "Done": back to setup, or on to the lobby.
func _close_picking() -> void:
	_drop_picking()
	_lobby().show_toy(_alone().me().look)
	if setup != null:
		setup.visible = true
		setup.show_toy(_alone().me().look)
		setup.focus_toy()
		return
	lobby.visible = true
	if _picked_from_lobby:
		_picked_from_lobby = false
		_lobby().focus_toy()
	else:
		lobby.focus_start()


func _on_picked(color: int, hat: String, animal: String, face: String) -> void:
	var error := _alone().pick_look(color, hat, animal, face)
	# In the party all the same; only the next start of the app would not know it.
	if error != OK:
		push_warning("The look was not kept: error %d" % error)
	_lobby().build_ahead()


func _open_namer() -> void:
	picking.visible = false
	namer = NamePage.new()
	namer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	namer.done.connect(_on_named)
	namer.back_chosen.connect(_close_namer)
	_shell.add_child(namer)
	added.emit()
	namer.open(NameFile.new().saved(), PartyAlone.SEAT)


func _on_named(player_name: String) -> void:
	var error := NameFile.new().keep(player_name)
	if error != OK:
		push_warning("The name was not kept: error %d" % error)
	_alone().rename(player_name)
	_lobby().build_ahead()
	_close_namer()


func _close_namer() -> void:
	_shell.remove_child(namer)
	namer.queue_free()
	namer = null
	picking.visible = true
	picking.show_name(_alone().me().name)
	picking.open()
