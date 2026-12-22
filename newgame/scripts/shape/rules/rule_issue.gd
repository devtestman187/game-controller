## One issue a puzzle rule finds: the rule's Dart enum name ("id", "kind", "held", "listing"), the piece it is about ("" when none) and the words a player-facing check prints.
extends RefCounted

var rule: String
var part: String
var message: String


func _init(rule_name: String, part_id: String, text: String) -> void:
	rule = rule_name
	part = part_id
	message = text
