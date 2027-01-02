## The "Host and join" scene (the scene contract is at the top of start.gd): a Host and a Join button, and the page
## each one opens. Back, on the remote or on screen, leaves the whole scene, which closes the host's sockets.
extends Control

const Flags := preload("res://scripts/flags.gd")
const HostPage := preload("res://scripts/join/host_page.gd")
const HostServer := preload("res://scripts/join/host_server.gd")
const PlayerPage := preload("res://scripts/join/player_page.gd")
const Finder := preload("res://scripts/join/finder.gd")
const LastHostFile := preload("res://scripts/join/last_host_file.gd")
const SweepFinder := preload("res://scripts/join/sweep_finder.gd")
const UdpSocket := preload("res://scripts/join/udp_socket.gd")
const Style := preload("res://scripts/style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const SpeedResults := preload("res://scripts/speed_results.gd")
const SearchResult := preload("res://scripts/join/search_result.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const Graphics := preload("res://scripts/graphics.gd")

const ALL_INTERFACES := "*"
## The least height a finger can hit.
static var MIN_TOUCH_PX: float = preload("res://scripts/limits.gd").MIN_TOUCH_PX

@warning_ignore("unused_signal")
signal finished
signal back_requested

## What a scene gets unless a test replaces it. Static, so the test base replaces them once for every scene.
static var default_finder := func(own: Callable) -> Finder: return real_finder(own)
static var default_interfaces := func() -> Array: return IP.get_local_interfaces()
static var default_last_host := func() -> LastHostFile: return LastHostFile.new()
static var default_graphics := func() -> Graphics: return Graphics.new()

var make_finder: Callable = default_finder
var interfaces: Callable = default_interfaces
var last_host: LastHostFile = default_last_host.call()
## For tests on one machine: a join number may then mean this device.
var loopback_ok := false
var flags: Flags
var safe: Variant = null
## The graphics choices; set before the scene enters the tree, else the saved ones are read.
var graphics: Graphics
## Where a search's summary is kept; set by the start page, null keeps nothing.
var results: SpeedResults = null
## The local day and time; tests replace it.
var clock := func() -> String: return Time.get_datetime_string_from_system(false, true).left(16)
## Where the host listens and which addresses the device has. Tests replace all three before pressing Host.
var bind_address := ALL_INTERFACES
var port := HostServer.DEFAULT_PORT
var addresses := func() -> PackedStringArray: return IP.get_local_addresses()
var host: HostPage
var host_button := Style.button("Host")
var join_button := Style.button("Join")
var back_button := Style.button("Back")
var player: PlayerPage

var _paper := ColorRect.new()
var _title := Style.label("Host and join", Style.title_font(), 16)


## The finder of the game as shipped. Every host answers the finding question on the game's usual port.
static func real_finder(own_interfaces: Callable) -> Finder:
	return SweepFinder.new(UdpSocket.new(), own_interfaces, HostServer.DEFAULT_PORT)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if graphics == null:
		graphics = default_graphics.call()
	graphics.use_flags(flags if flags != null else Flags.parse([]))
	_paper.color = Style.PAPER
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for node: Control in [_paper, _title, host_button, join_button, back_button]:
		add_child(node)
	host_button.pressed.connect(_open_host)
	join_button.pressed.connect(_open_join)
	back_button.pressed.connect(_on_back)
	resized.connect(_lay_out)
	_lay_out()
	host_button.grab_focus()


func _open_host() -> void:
	host = HostPage.new()
	host.bind_address = bind_address
	host.port = port
	host.addresses = addresses
	host.graphics = graphics
	host.timers = flags != null and flags.timers
	add_child(host)
	host.rally.changed.connect(_on_rally_changed)
	_leave_entry()


## The race screen takes the whole screen; the "Rally" button comes and goes with the phones.
func _on_rally_changed() -> void:
	_paper.visible = not host.rally.racing()
	back_button.visible = not host.rally.racing()
	_lay_out()
	host.rally.choose(back_button)


func _open_join() -> void:
	player = PlayerPage.new()
	player.port = port
	player.interfaces = interfaces
	player.finder = make_finder.call(interfaces)
	player.last_host = last_host
	player.loopback_ok = loopback_ok
	player.trial_log.on = true
	player.trial_log.keep = _keep_search
	add_child(player)
	player.race.driving_changed.connect(_on_driving_changed)
	_leave_entry()
	player.focus_first(back_button)


## The client also changes state while the page is leaving the tree, where there is nothing to lay out.
func _on_driving_changed() -> void:
	if is_inside_tree():
		_lay_out()


## The search's summary line goes under "Last results".
func _keep_search(line: String) -> void:
	if results != null:
		results.add(SearchResult.of(line, clock.call()))


## Back goes one step: from a race to the Host page, from the typed address to the search, else out of the scene.
## The system Back (start.gd) asks this too, so both do the same.
func go_back() -> bool:
	if host != null:
		return host.rally.go_back()
	return player != null and player.step_back()


func _on_back() -> void:
	if not go_back():
		back_requested.emit()


func _leave_entry() -> void:
	for node: Control in [_title, host_button, join_button]:
		node.visible = false
	back_button.visible = true
	# Above the page just opened, so a touch reaches it.
	move_child(back_button, -1)
	_lay_out()
	back_button.grab_focus()


## The paper covers the whole screen; everything on it keeps to the safe area.
func _lay_out() -> void:
	_paper.size = get_viewport_rect().size
	var area := SafeArea.of(get_viewport(), safe)
	_place_line(_title, area, Vector2(0.1, 0.1))
	_place_button(host_button, area, Vector2(0.34, 0.16))
	_place_button(join_button, area, Vector2(0.53, 0.16))
	# In a race the wide Back would lie between the thumbs.
	if player != null and player.race.driving():
		_place_corner(back_button, area)
	else:
		_place_button(back_button, area, Vector2(0.83, 0.14))
	if host != null:
		host.view.lay_out(area)
		host.rally.lay_out(area, back_button)
	if player != null:
		player.lay_out(area)


## share: [top, font size] of the area's height.
func _place_line(line: Label, area: Rect2, share: Vector2) -> void:
	line.add_theme_font_size_override("font_size", int(area.size.y * share.y))
	line.position = area.position + Vector2(0, area.size.y * share.x)
	line.size = Vector2(area.size.x, 0)


## Where the race for one has its Back.
func _place_corner(button: Button, area: Rect2) -> void:
	var corner := RaceHud.corner_rect(area)
	button.add_theme_font_size_override("font_size", roundi(area.size.y * RaceHud.TEXT_HIGH))
	button.position = corner.position
	button.size = corner.size


## share: [top, height] of the area's height; half as wide as the area, in its middle.
func _place_button(button: Button, area: Rect2, share: Vector2) -> void:
	button.add_theme_font_size_override("font_size", int(area.size.y * share.y * 0.45))
	button.size = Vector2(area.size.x * 0.5, maxf(area.size.y * share.y, MIN_TOUCH_PX))
	button.position = area.position + Vector2(area.size.x * 0.25, area.size.y * share.x)
