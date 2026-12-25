## "Play here" over the shell: the hosting of one player on this device. First the picking page; there is no lobby, so
## setup stands next, comes back with a New party, carries the own toy that opens the picking page again, and its Back
## leads to the title.
extends "res://scripts/party/screens/hosting_gate.gd"

const AloneHost := preload("res://scripts/party/screens/alone_host.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const NameFile := preload("res://scripts/party/name_file.gd")


func open(_tv: bool) -> void:
	_open_host(AloneHost.new())
	_open_picking()


## From the name page to the picking page, from there to setup if it came from there; More to setup; else to the title.
func go_back() -> bool:
	if namer != null:
		namer.go_back()
		return true
	if more != null:
		_close_more()
		return true
	if picking != null:
		if setup != null:
			_close_picking()
			return true
		_drop_picking()
	if setup != null:
		close_setup()
	_close_host()
	return false


func stand_behind(covered: bool, rally: RallyPage) -> void:
	var alone: AloneHost = host
	alone.corner = null if rally == null else rally.corner
	if not covered and picking == null:
		_open_setup()


func lay_out(area: Rect2) -> void:
	super(area)
	if picking != null:
		picking.lay_out(area)
	if namer != null:
		namer.lay_out(area)


func _plays_alone() -> bool:
	return true


func _leave_setup() -> void:
	back_chosen.emit()


func _open_setup() -> void:
	super()
	setup.show_toy(_alone().me().look)
	setup.toy_chosen.connect(_on_toy)


func _alone() -> PartyAlone:
	return host.party_host


func _on_toy() -> void:
	setup.visible = false
	_open_picking()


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
	picking.open()


func _drop_picking() -> void:
	_shell.remove_child(picking)
	picking.queue_free()
	picking = null


## "Done": on to setup, or back to it.
func _close_picking() -> void:
	_drop_picking()
	if setup == null:
		_open_setup()
		return
	setup.visible = true
	setup.show_toy(_alone().me().look)
	setup.focus_toy()


func _on_picked(color: int, hat: String) -> void:
	var error := _alone().pick_look(color, hat)
	# In the party all the same; only the next start of the app would not know it.
	if error != OK:
		push_warning("The look was not kept: error %d" % error)


func _open_namer() -> void:
	picking.visible = false
	namer = NamePage.new()
	namer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	namer.done.connect(_on_named)
	namer.back_chosen.connect(_close_namer)
	_shell.add_child(namer)
	added.emit()
	namer.open(_alone().me().name)


func _on_named(player_name: String) -> void:
	var error := NameFile.new().keep(player_name)
	if error != OK:
		push_warning("The name was not kept: error %d" % error)
	_alone().rename(player_name)
	_close_namer()


func _close_namer() -> void:
	_shell.remove_child(namer)
	namer.queue_free()
	namer = null
	picking.visible = true
	picking.open()
