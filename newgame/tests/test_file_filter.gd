## Which files --only and --skip leave. What the runner does with them is test_runner.gd's.
extends "res://tests/case.gd"

const FileFilter := preload("res://tests/file_filter.gd")
const ALPHA := "test_alpha_one.gd"
const BETA := "test_beta_two.gd"
## As a folder lists them: in no order that counts, with files that are no tests.
const NAMES: PackedStringArray = [BETA, "test_beta_two.gd.uid", "case.gd", ALPHA]


func _files(only: String, skip: String) -> Array[String]:
	return FileFilter.test_files(NAMES, only, skip)


func test_no_filter_takes_every_test_file_in_order() -> void:
	eq(_files("", ""), [ALPHA, BETA] as Array[String], "files")


func test_only_takes_the_named_group() -> void:
	eq(_files("test_alpha_", ""), [ALPHA] as Array[String], "files")


func test_skip_leaves_the_group_out() -> void:
	eq(_files("", "test_alpha_"), [BETA] as Array[String], "files")


func test_only_then_skip_work_together() -> void:
	eq(_files("test_", "test_beta_"), [ALPHA] as Array[String], "files")


func test_only_takes_a_list_of_prefixes() -> void:
	eq(_files("test_alpha_,test_beta_", ""), [ALPHA, BETA] as Array[String], "files")


func test_skip_takes_a_list_of_prefixes() -> void:
	eq(_files("", "test_alpha_,test_beta_"), [] as Array[String], "files")


func test_every_prefix_of_a_list_counts() -> void:
	eq(_files("", "test_nothing_,test_alpha_"), [BETA] as Array[String], "files")


## An empty entry must not match every file.
func test_a_trailing_comma_adds_no_prefix() -> void:
	eq(_files("test_alpha_,", ""), [ALPHA] as Array[String], "files")


func test_a_prefix_matching_nothing_takes_nothing() -> void:
	eq(_files("test_nothing_", ""), [] as Array[String], "files")


## The groups of tools/newgame-tests.sh name their files in full: a file whose name only starts the same stays out.
func test_a_whole_file_name_takes_that_file_alone() -> void:
	var names: PackedStringArray = ["test_a.gd", "test_a_more.gd", "test_ab.gd"]
	eq(FileFilter.test_files(names, "test_a.gd", ""), ["test_a.gd"] as Array[String], "files")
