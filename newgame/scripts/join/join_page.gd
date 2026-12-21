## The "Host and join" scene (the scene contract is at the top of start.gd): a Host and a Join button, and the page
## each one opens. Back, on the remote or on screen, leaves the whole scene, which closes the host's sockets.
extends Control

const Flags := preload("res://scripts/flags.gd")
const HostPage := preload("res://scripts/join/host_page.gd")
const HostServer := preload("res://scripts/join/host_server.gd")
const Style := preload("res://scripts/style.gd")
const SafeArea := preload("res://scripts/safe_area.gd")

const ALL_INTERFACES := "*"
## The least height a finger can hit.
const MIN_TOUCH_PX := 48.0

@warning_ignore("unused_signal")
signal finished
signal back_requested

var flags: Flags
var safe: Variant = null
## Where the host listens and which addresses the device has. Tests replace all three before pressing Host.
var bind_address := ALL_INTERFACES
var port := HostServer.DEFAULT_PORT
var addresses := func() -> PackedStringArray: return IP.get_local_addresses()
var host: HostPage
var host_button := Style.button("Host")
var join_button := Style.button("Join")
var back_button := Style.button("Back")
## The Join page's place until it is built.
var soon := Style.label("Join is coming soon", Style.number_font(), 16)

var _paper := ColorRect.new()
var _title := Style.label("Host and join", Style.title_font(), 16)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paper.color = Style.PAPER
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for node: Control in [_paper, _title, host_button, join_button, soon, back_button]:
		add_child(node)
	soon.visible = false
	back_button.visible = false
	host_button.pressed.connect(_open_host)
	join_button.pressed.connect(_open_join)
	back_button.pressed.connect(back_requested.emit)
	resized.connect(_lay_out)
	_lay_out()
	host_button.grab_focus()


func _open_host() -> void:
	host = HostPage.new()
	host.bind_address = bind_address
	host.port = port
	host.addresses = addresses
	add_child(host)
	_leave_entry()


func _open_join() -> void:
	soon.visible = true
	_leave_entry()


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
	_place_line(soon, area, Vector2(0.35, 0.07))
	_place_button(host_button, area, Vector2(0.34, 0.16))
	_place_button(join_button, area, Vector2(0.53, 0.16))
	_place_button(back_button, area, Vector2(0.83, 0.14))
	if host != null:
		host.view.lay_out(area)


## share: [top, font size] of the area's height.
func _place_line(line: Label, area: Rect2, share: Vector2) -> void:
	line.add_theme_font_size_override("font_size", int(area.size.y * share.y))
	line.position = area.position + Vector2(0, area.size.y * share.x)
	line.size = Vector2(area.size.x, 0)


## share: [top, height] of the area's height; half as wide as the area, in its middle.
func _place_button(button: Button, area: Rect2, share: Vector2) -> void:
	button.add_theme_font_size_override("font_size", int(area.size.y * share.y * 0.45))
	button.size = Vector2(area.size.x * 0.5, maxf(area.size.y * share.y, MIN_TOUCH_PX))
	button.position = area.position + Vector2(area.size.x * 0.25, area.size.y * share.x)
