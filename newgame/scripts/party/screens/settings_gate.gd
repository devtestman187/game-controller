## "Settings": it adds the title's button, opens the page over the hidden title or lobby, and the name page from there.
## "Data sharing" is its own gate's (sharing_gate.gd), reached from here, as are its Back and its place. "Credits" and
## its "Licenses" open from here too. Every screen has something to set: "Colorblind mode" if nothing else.
extends RefCounted

const Device := preload("res://scripts/device.gd")
const Graphics := preload("res://scripts/graphics.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Title := preload("res://scripts/party/screens/title_page.gd")
const SettingsPage := preload("res://scripts/party/screens/settings_page.gd")
const NamePage := preload("res://scripts/party/screens/name_page.gd")
const MusicPage := preload("res://scripts/party/screens/music_page.gd")
const CreditsPage := preload("res://scripts/party/screens/credits_page.gd")
const LicensesPage := preload("res://scripts/party/screens/licenses_page.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const AloneLobby := preload("res://scripts/party/screens/alone_lobby.gd")
const Pages := preload("res://scripts/party/screens/shell_pages.gd")
const SharingGate := preload("res://scripts/party/screens/sharing_gate.gd")
const PhoneStats := preload("res://scripts/stats/phone_stats.gd")
const PlaySettings := preload("res://scripts/stats/play_settings.gd")

## Tests replace it, so none touches the player's stick.
static var default_tuning_path := "user://shape_tuning.json"
## The picture choices when the shell has none; tests replace it too.
static var default_graphics_path := "user://graphics.json"

var page: SettingsPage
var namer: NamePage
var music: MusicPage
var credits: CreditsPage
var licenses: LicensesPage
## "Data sharing", also the one of the first start.
var sharing: SharingGate

var _shell: Control
## The page Settings covers, and what takes the focus back there; unset unless open.
var _behind: Control
var _refocus: Callable
var _phone := false
var _graphics: Graphics
var _safe: Variant = null
var _race: RaceFile


func _init(shell: Control) -> void:
	_shell = shell
	sharing = SharingGate.new(shell)
	sharing.added.connect(_lay_out)


## Returns the graphics choices to share with the rest of the party: the given ones, else the saved ones.
func offer(title: Title, phone: bool, graphics: Graphics, safe: Variant, race: RaceFile) -> Graphics:
	_phone = phone
	_graphics = graphics if graphics != null else Graphics.new(GraphicsFile.new(default_graphics_path))
	_safe = safe
	_race = race
	PhoneStats.settings = PlaySettings.of.bind(race, default_tuning_path)
	sharing.title = title
	var button := title.add_settings()
	button.pressed.connect(open_over.bind(title, button.grab_focus))
	_shell.resized.connect(_lay_out)
	return _graphics


## One step back: from the typed name to the list, from "Licenses" to "Credits", from the name page, "Sound", "Credits"
## or "Data sharing" to Settings, from Settings to the page under it; at the first start "Data sharing" to the title.
## False when none of them is open.
func go_back() -> bool:
	if sharing.go_back():
		return true
	if namer != null:
		namer.go_back()
	elif music != null:
		_close_music()
	elif licenses != null:
		_close_licenses()
	elif credits != null:
		_close_credits()
	elif page != null:
		_close()
	else:
		return false
	return true


## The page a press would land on; null where Settings is not open.
func front_page() -> Control:
	return Pages.in_front([sharing.page, namer, music, licenses, credits, page])


func open_over(behind: Control, refocus: Callable) -> void:
	_behind = behind
	_refocus = refocus
	_behind.visible = false
	page = SettingsPage.new(_phone, _graphics, _race, GraphicsFile.new(default_tuning_path), NameFile.new())
	page.back_chosen.connect(_close)
	page.name_chosen.connect(_open_namer)
	page.music_chosen.connect(_open_music)
	page.credits_chosen.connect(_open_credits)
	page.sharing_chosen.connect(func() -> void: sharing.open(page, page.focus_sharing, true))
	# The test pages take the place of the party's page: over a lobby they would send everybody home.
	var title := behind as Title
	if title != null and Device.test_pages_in_settings.call():
		page.add_test_pages().pressed.connect(title.test_pages.emit)
	Pages.open(_shell, page)
	_lay_out()
	page.show_page()


## The party starts under it: the pages go, and what they covered stays hidden.
func drop() -> void:
	sharing.drop()
	if namer != null:
		_drop_namer()
	if music != null:
		_drop_music()
	if licenses != null:
		_drop_licenses()
	if credits != null:
		_drop_credits()
	if page != null:
		_drop_page()


func _close() -> void:
	_drop_page()
	_behind.visible = true
	_refocus.call()


func _drop_page() -> void:
	Pages.close(page)
	page = null


func _drop_namer() -> void:
	Pages.close(namer)
	namer = null


func _open_namer() -> void:
	namer = NamePage.new()
	namer.done.connect(_keep)
	namer.back_chosen.connect(_close_namer)
	page.visible = false
	Pages.open(_shell, namer)
	_lay_out()
	# Over the lobby of "Play here" the player is number 1; else no number is known.
	namer.open(NameFile.new().saved(), PartyAlone.SEAT if _behind is AloneLobby else 0)


func _keep(name: String) -> void:
	var file := NameFile.new()
	if file.saved() != name or not file.asked():
		var error := file.keep(name)
		if error != OK:
			push_error("cannot save the name: " + error_string(error))
	_close_namer()


func _close_namer() -> void:
	_drop_namer()
	page.visible = true
	page.refresh()
	page.show_page()


func _open_music() -> void:
	music = MusicPage.new()
	music.back_chosen.connect(_close_music)
	page.visible = false
	Pages.open(_shell, music)
	_lay_out()
	music.show_page()


func _close_music() -> void:
	_drop_music()
	page.visible = true
	page.music_button.grab_focus()


func _drop_music() -> void:
	Pages.close(music)
	music = null


func _open_credits() -> void:
	credits = CreditsPage.new()
	credits.back_chosen.connect(_close_credits)
	credits.licenses_chosen.connect(_open_licenses)
	page.visible = false
	Pages.open(_shell, credits)
	_lay_out()
	credits.show_page()


func _close_credits() -> void:
	_drop_credits()
	page.visible = true
	page.focus_credits()


func _drop_credits() -> void:
	Pages.close(credits)
	credits = null


func _open_licenses() -> void:
	licenses = LicensesPage.new()
	licenses.back_chosen.connect(_close_licenses)
	credits.visible = false
	Pages.open(_shell, licenses)
	_lay_out()
	licenses.show_page()


func _close_licenses() -> void:
	_drop_licenses()
	credits.visible = true
	credits.focus_licenses()


func _drop_licenses() -> void:
	Pages.close(licenses)
	licenses = null


func _lay_out() -> void:
	var area := SafeArea.of(_shell.get_viewport(), _safe)
	sharing.lay_out(area)
	if credits != null:
		credits.lay_out(area)
	if licenses != null:
		licenses.lay_out(area)
	if music != null:
		music.lay_out(area)
	if page != null:
		page.lay_out(area)
	if namer != null:
		namer.lay_out(area)
