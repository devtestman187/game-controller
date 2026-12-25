## The files that several test files write or remove are this process's own: several test groups run at once, and on
## one shared path one run removes what another has just kept.
extends "res://tests/party_host_case.gd"

const NameFile := preload("res://scripts/party/name_file.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")


func test_the_shared_files_are_in_this_processes_own_folder() -> void:
	var own := "res://build/probe/run_%d/" % OS.get_process_id()
	mount_host()
	var paths: Array[String] = [NameFile.default_path, SetupFile.default_path, HostPage.default_save_path,
		hosting.save_path, JoinParty.default_look_path]
	for path in paths:
		check(path.begins_with(own), "%s is under %s" % [path, own])


## A party test that wrote to one fixed file under the build folder would share it with every other run.
func test_no_party_test_holds_a_fixed_probe_path() -> void:
	var holders: Array[String] = []
	for file_name in DirAccess.get_files_at("res://tests"):
		var is_party := file_name.begins_with("test_party_") or (file_name.begins_with("party_") and file_name.ends_with("_case.gd"))
		if is_party and FileAccess.get_file_as_string("res://tests/" + file_name).contains("res://build/probe/"):
			holders.append(file_name)
	check(holders.is_empty(), "party tests with a fixed res://build/probe/ path: %s" % ", ".join(PackedStringArray(holders)))
