## Base of the music tests: a list of seven pieces, tones for their files, and the party page with its music gate.
extends "res://tests/party_pause_case.gd"

const MusicList := preload("res://scripts/sound/music_list.gd")
const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const Choices := preload("res://scripts/sound/music_choices.gd")
const MusicGate := preload("res://scripts/party/screens/music_gate.gd")
const FakeLoader := preload("res://tests/fake_music_loader.gd")
const Result := preload("res://scripts/party/party_result.gd")

const PIECES := """[
 {"file": "dance-c.ogg", "game": "both", "name": "Dance", "seconds": 1.0, "loop_start_s": 0.1, "loop_end_s": 0.9},
 {"file": "pop-a.ogg", "game": "both", "name": "Pop", "seconds": 1.0, "loop_start_s": 0.1, "loop_end_s": 0.9},
 {"file": "town-1.ogg", "game": "town", "name": "Sunny", "seconds": 1.0, "loop_start_s": 0.1, "loop_end_s": 0.9},
 {"file": "calm-1.ogg", "game": "calm", "name": "Cloud", "seconds": 1.0, "loop_start_s": 0.1, "loop_end_s": 0.9},
 {"file": "rally-1.ogg", "game": "rally", "name": "Big Beat", "seconds": 1.0, "loop_start_s": 0.1},
 {"file": "rally-2.ogg", "game": "rally", "name": "Long Race", "seconds": 1.0, "loop_start_s": 0.1},
 {"file": "shape-1.ogg", "game": "shape", "name": "Marimba", "seconds": 1.0, "loop_start_s": 0.1,
  "busy": {"file": "shape-1-drums.ogg", "tune_db": -1.5, "beats": [[0.0, 0.5]]}},
 {"file": "shape-2.ogg", "game": "shape", "name": "Whistle", "seconds": 1.0, "loop_start_s": 0.1,
  "busy": {"file": "shape-2-drums.ogg", "tune_db": -1.5, "beats": [[0.0, 0.5]]}}
]"""


func _init() -> void:
	super()
	var folder := run_path("music_set")
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(folder.path_join(MusicList.LIST_FILE), FileAccess.WRITE)
	file.store_string(PIECES)
	file.close()
	MusicList.default_folder = folder
	MusicGate.default_loader = func() -> MusicLoader: return FakeLoader.new()
	# The music is measured alone: a crowd would turn it down (test_effects_gate.gd has that).
	NetEffectsGate.default_loader = _never_loads


static func _never_loads() -> MusicLoader:
	var loader := FakeLoader.new()
	loader.holding = true
	return loader


func unmount() -> void:
	super()
	MusicGate.default_loader = func() -> MusicLoader: return MusicLoader.new()


func _gate() -> MusicGate:
	return page.find_child("MusicGate", false, false) as MusicGate


## The file name of the piece that plays or fades in; "" for silence.
func _plays() -> String:
	await settle()
	return _gate().player.playing_path().get_file()


func _bus_level() -> float:
	return AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music"))


## The party page of a big screen on its title, not yet hosting.
func _open_page(kind := Page.Kind.BIG, screen: Array = SCREENS[1]) -> void:
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = screen[1]
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	await mount(page, screen[0])
	_port = HostPage.default_port
	_save = HostPage.default_save_path


## The named control that shows, wherever it is on the page.
func _seen(node_name: String) -> Control:
	for node: Node in page.find_children(node_name, "", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and not control.is_queued_for_deletion():
			return control
	return null


func _tap(node_name: String) -> void:
	var control := _seen(node_name)
	check(control != null, node_name + " shows")
	if control != null:
		await _click(control.get_global_rect().get_center())


## The words on the named row's choice.
func _words(key: String) -> String:
	var button := _seen("music_%s_value" % key) as Button
	return "" if button == null else button.text


func _focus_name() -> String:
	var at := _focus()
	return "" if at == null else str(at.name)
