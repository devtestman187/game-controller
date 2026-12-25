## The files that several test files write or remove are this process's own: the test groups run two at a time, and on
## one shared path one run removes what the other has just kept.
extends "res://tests/party_host_case.gd"

const NameFile := preload("res://scripts/party/name_file.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")


func test_the_shared_files_are_in_this_processes_own_folder() -> void:
	var own := "res://build/probe/run_%d/" % OS.get_process_id()
	mount_host()
	var paths: Array[String] = [NameFile.default_path, SetupFile.default_path, HostPage.default_save_path,
		hosting.save_path]
	for path in paths:
		check(path.begins_with(own), "%s is under %s" % [path, own])
