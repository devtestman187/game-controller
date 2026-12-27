## Joining somebody's party, over the shell: the name page before this device's first join and from the lobby's name,
## then the phone's page with today's join page in it, and the Back that goes one step. It opens and closes them.
extends "res://scripts/party/screens/join_gate.gd"

const PhonePage := preload("res://scripts/party/screens/phone_page.gd")
const NamePage := preload("res://scripts/party/screens/name_page.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const QuietReturn := preload("res://scripts/party/screens/quiet_return.gd")
const JoinPage := preload("res://scripts/join/join_page.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")

## Back under today's pages, where the Join scene has it: shares of the safe area. Its text is a share of its height.
const LOW_TOP := 0.83
const LOW_HIGH := 0.14
const LOW_WIDE := 0.5
const LOW_TEXT := 0.063

## Null unless this device is joining.
var phone: PhonePage
## Null unless open; over the phone's page when both are.
var namer: NamePage

var _shell: Control
var _file := NameFile.new()
## This device's name; empty while the player has none.
var _name := ""
var _back: Button
var _area := Rect2()
## The player left a lobby by Back and may want another big screen, so no try is made by itself until they are seated
## again. A new app starts without it.
var _left_on_purpose := false


func _init(shell: Control) -> void:
	_shell = shell


## The title's "Join a party": the name page first on a device that was never asked for its name.
func open() -> void:
	# Settings may have changed or cleared it.
	_name = _file.saved()
	if not _file.asked():
		_open_namer()
	else:
		_open_phone()


## One step back: from the name page to where it came from, from the typed address to the search, else out to the title. False when nothing is open.
func go_back() -> bool:
	if namer != null:
		namer.go_back()
	elif phone == null:
		return false
	elif not phone.look.close() and not phone.pause_asked() and not phone.player.step_back():
		_left_on_purpose = _left_on_purpose or phone.seated()
		_leave()
	return true


func lay_out(area: Rect2) -> void:
	_area = area
	if phone != null:
		phone.lay_out(area)
		_place_back()
	if namer != null:
		namer.lay_out(area)


func is_open() -> bool:
	return phone != null or namer != null


func has_phone() -> bool:
	return phone != null


func phone_in_front() -> bool:
	return phone != null and namer == null


func name_page() -> Control:
	return namer


func swallows_back() -> bool:
	return phone.swallows_back()


func pass_time(delta_s: float) -> void:
	if phone != null:
		phone.pass_time(delta_s)


func _open_namer() -> void:
	namer = NamePage.new()
	namer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	namer.done.connect(_on_named)
	namer.back_chosen.connect(_on_name_back)
	if phone != null:
		phone.visible = false
		_back.visible = false
	_shell.add_child(namer)
	added.emit()
	namer.open(_name, 0 if phone == null else phone.player.client.seat())


func _close_namer() -> void:
	_shell.remove_child(namer)
	namer.queue_free()
	namer = null


func _open_phone() -> void:
	phone = PhonePage.new()
	var player := phone.player
	player.interfaces = JoinPage.default_interfaces
	player.finder = JoinPage.default_finder.call(player.interfaces)
	player.last_host = JoinPage.default_last_host.call()
	player.client.set_player_name(_name)
	_shell.add_child(phone)
	graphics.dress(phone.pages.lot.picture)
	phone.left.connect(_leave)
	# Later, as the client also changes state while the page is leaving the tree, when no child can be taken out.
	phone.changed.connect(_on_phone_changed, CONNECT_DEFERRED)
	phone.lobby.name_chosen.connect(_open_namer)
	phone.look.change_name.connect(_open_namer)
	phone.lobby.show_name(_name)
	player.race.driving_changed.connect(_on_driving_changed)
	_back = Parts.button("LeaveJoin", "Back")
	_back.pressed.connect(go_back)
	_shell.add_child(_back)
	added.emit()
	_back.grab_focus()
	player.focus_first(_back)
	player.client.state_changed.connect(_on_line)
	if not _left_on_purpose:
		QuietReturn.try_once(player)


func _on_line(state: JoinClient.State) -> void:
	if state == JoinClient.State.PLAYING:
		_left_on_purpose = false


func _on_named(name: String) -> void:
	_name = name
	# Not kept means the name is asked again next time; the file's error says nothing about the name.
	var error := _file.keep(name)
	if error != OK:
		push_warning("The name was not kept: error %d" % error)
	_close_namer()
	if phone == null:
		_open_phone()
		return
	phone.player.client.set_player_name(name)
	phone.lobby.show_name(name)
	phone.look.tell()
	_show_phone()


func _on_name_back() -> void:
	_close_namer()
	if phone == null:
		left.emit()
	else:
		_show_phone()


func _show_phone() -> void:
	phone.uncover()
	_on_phone_changed()


## Names change in the lobby only, so a name page over a party that left it closes.
func _on_phone_changed() -> void:
	if phone == null or not _shell.is_inside_tree():
		return
	if namer != null:
		if phone.seated() and phone.lobby.visible:
			return
		_close_namer()
		phone.uncover()
	added.emit()


## The client also changes state while the page is leaving the tree, where there is nothing to lay out.
func _on_driving_changed() -> void:
	if _shell.is_inside_tree():
		added.emit()


## In the lobby Back is in the left corner; under today's pages it is where the Join scene has it, and in a race without
## a party in the right corner. After a party's Start there is none. The words for a phone turned away have their own.
func _place_back() -> void:
	_back.visible = namer == null and not phone.turned_away() and not phone.started() and not phone.look.visible
	if phone.seated():
		Parts.place(_back, Parts.left_corner_rect(_area), Parts.CORNER_TEXT, _area)
		# What today's search linked to Back is covered now.
		_back.focus_neighbor_top = NodePath()
	elif phone.player.race.driving():
		Parts.place(_back, RaceHud.corner_rect(_area), RaceHud.TEXT_HIGH, _area)
	else:
		var size := Vector2(_area.size.x * LOW_WIDE, maxf(_area.size.y * LOW_HIGH, SpeedLog.MIN_TOUCH_PX))
		var at := _area.position + Vector2((_area.size.x - size.x) / 2.0, _area.size.y * LOW_TOP)
		Parts.place(_back, Rect2(at, size), LOW_TEXT, _area)


## Closing the client ends the asking; the pages go at once, so the next press can't reach them.
func _leave() -> void:
	phone.player.client.close()
	_shell.remove_child(phone)
	phone.queue_free()
	phone = null
	_shell.remove_child(_back)
	_back.queue_free()
	_back = null
	left.emit()
