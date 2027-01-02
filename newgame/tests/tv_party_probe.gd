## Run by test_start_tv_party.gd in a process of its own, where nothing has loaded the phone's part before: a TV's
## party page opens, hosts a party and ends it, and says after each step which of those scripts are loaded. It loads
## no test case, as that one brings the phone's part in.
extends SceneTree

const Page := preload("res://scripts/party/screens/party_page.gd")
const RunFolder := preload("res://tests/run_folder.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const RaceFile := preload("res://scripts/race/race_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphics := preload("res://tests/fake_graphics_file.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const Settings := preload("res://scripts/party/screens/settings_gate.gd")
const ColorHelp := preload("res://scripts/party/color_help.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")
const TitleGate := preload("res://scripts/party/screens/title_gate.gd")
const TitleWorld := preload("res://scripts/title/title_world.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const SharingGate := preload("res://scripts/party/screens/sharing_gate.gd")

## The phone's part: the gate, its page and the join page under it.
const PHONE_PART: Array[String] = [
	"res://scripts/party/screens/phone_gate.gd", "res://scripts/party/screens/phone_page.gd",
	"res://scripts/join/join_page.gd", "res://scenes/join.tscn",
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_keep_off_the_players_files()
	_say("before")
	var page := Page.new()
	page.kind = Page.Kind.TV
	page.graphics = Graphics.new(FakeGraphics.new(""))
	root.size = Vector2i(1920, 1080)
	root.add_child(page)
	await _pictures()
	print("PROBE hosting=%s" % (page.host != null and page.lobby != null))
	_say("hosting")
	page.pass_time(1.0)
	page.swallows_back()
	page.go_back()
	await _pictures()
	print("PROBE ended=%s" % (page.host == null and page.title.visible))
	_say("ended")
	root.remove_child(page)
	page.free()
	RunFolder.remove(RunFolder.path)
	quit()


func _pictures() -> void:
	for i in 10:
		await process_frame


func _say(step: String) -> void:
	for path in PHONE_PART:
		if ResourceLoader.has_cached(path):
			print("PROBE %s loaded %s" % [step, path])
	print("PROBE %s done" % step)


# The same files a test run keeps to itself (case.gd), those a TV's page can reach.
func _keep_off_the_players_files() -> void:
	DirAccess.make_dir_recursive_absolute(RunFolder.path)
	var at := func(file_name: String) -> String: return RunFolder.path.path_join(file_name)
	TitleGate.default_world = func() -> TitleWorld: return null
	ColorHelp.default_path = at.call("color_help.json")
	ColorHelp.follow_own()
	Settings.default_tuning_path = at.call("any_tuning.json")
	Settings.default_graphics_path = at.call("any_graphics.json")
	NameFile.default_path = at.call("phone_name.json")
	JoinParty.default_look_path = at.call("phone_look.json")
	SetupFile.default_path = at.call("hosted_setup.json")
	Page.default_race_file = func() -> RaceFile: return FakeRaceFile.new()
	HostPage.default_bind = "127.0.0.1"
	HostPage.default_addresses = func() -> PackedStringArray: return PackedStringArray()
	HostPage.default_port = 0
	HostPage.default_save_path = at.call("hosted_party.json")
	SharingFile.default_path = at.call("data_sharing.json")
	# As after "Later": this probe is not about "Data sharing".
	SharingGate.later_said = true
