## The title's "Settings": it adds the button where there is something to set, opens the page over the hidden title,
## and the name page from there. A big screen with no picture switch gets no button.
extends RefCounted

const Graphics := preload("res://scripts/graphics.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Title := preload("res://scripts/party/screens/title_page.gd")
const SettingsPage := preload("res://scripts/party/screens/settings_page.gd")
const NamePage := preload("res://scripts/party/screens/name_page.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")

## Tests replace it, so none touches the player's stick.
static var default_tuning_path := "user://shape_tuning.json"
## The picture choices when the shell has none; tests replace it too.
static var default_graphics_path := "user://graphics.json"

var page: SettingsPage
var namer: NamePage

var _shell: Control
var _title: Title
var _button: Button
var _phone := false
var _graphics: Graphics
var _safe: Variant = null
var _race: RaceFile


func _init(shell: Control) -> void:
	_shell = shell


## Returns the graphics choices to share with the rest of the party: the given ones, else the saved ones.
func offer(title: Title, phone: bool, graphics: Graphics, safe: Variant, race: RaceFile) -> Graphics:
	_title = title
	_phone = phone
	_graphics = graphics if graphics != null else Graphics.new(GraphicsFile.new(default_graphics_path))
	_safe = safe
	_race = race
	if phone or _graphics.offers_high() or _graphics.offers_upscale():
		_button = title.add_settings()
		_button.pressed.connect(_open)
		_shell.resized.connect(_lay_out)
	return _graphics


## One step back: from the typed name to the list, from the name page to Settings, from Settings to the title. False
## when Settings is not open.
func go_back() -> bool:
	if namer != null:
		namer.go_back()
	elif page != null:
		_close()
	else:
		return false
	return true


func _open() -> void:
	_title.visible = false
	page = SettingsPage.new(_phone, _graphics, _race, GraphicsFile.new(default_tuning_path), NameFile.new())
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.back_chosen.connect(_close)
	page.name_chosen.connect(_open_namer)
	_shell.add_child(page)
	_lay_out()
	page.show_page()


func _close() -> void:
	_shell.remove_child(page)
	page.queue_free()
	page = null
	_title.visible = true
	_button.grab_focus()


func _open_namer() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	namer = NamePage.new()
	namer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	namer.done.connect(_keep)
	namer.back_chosen.connect(_close_namer)
	page.visible = false
	_shell.add_child(namer)
	_lay_out()
	namer.open(NameFile.new().saved_or_pick(rng))


func _keep(name: String) -> void:
	var file := NameFile.new()
	if file.saved() != name:
		var error := file.keep(name)
		if error != OK:
			push_error("cannot save the name: " + error_string(error))
	_close_namer()


func _close_namer() -> void:
	_shell.remove_child(namer)
	namer.queue_free()
	namer = null
	page.visible = true
	page.refresh()
	page.show_page()


func _lay_out() -> void:
	var area := SafeArea.of(_shell.get_viewport(), _safe)
	if page != null:
		page.lay_out(area)
	if namer != null:
		namer.lay_out(area)
