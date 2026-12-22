## The listing check (the port of checkLevelFiles for the puzzle kind): an id the index lists with no file, and a file the index does not list. The words are the level kit's.
extends RefCounted

const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const RULE := "listing"
const FOLDER := "puzzles"
const KIND := "puzzle"


## The ids the file names make: a name starting with "_", the index and the kind's schema are not levels.
static func level_ids(files: Array[String]) -> Array[String]:
	var ids: Array[String] = []
	for file: String in files:
		if file.begins_with("_") or file == "index" or file == KIND + ".schema" or ids.has(file):
			continue
		ids.append(file)
	return ids


static func check(index: Array[String], files: Array[String]) -> Array[RuleIssue]:
	var issues: Array[RuleIssue] = []
	var present := level_ids(files)
	var listed: Array[String] = []
	for id: String in index:
		if not listed.has(id):
			listed.append(id)
	for id: String in listed:
		if not present.has(id):
			issues.append(RuleIssue.new(RULE, "",
				'index.json lists "%s" but %s/%s.json is missing. Add the file, or remove the id.' % [id, FOLDER, id]))
	for id: String in present:
		if not listed.has(id):
			issues.append(RuleIssue.new(RULE, "",
				'%s/%s.json is not listed in index.json. Add "%s" after the last %s of its level.' % [FOLDER, id, id, KIND]))
	return issues
