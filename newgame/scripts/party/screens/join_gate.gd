## What the party's shell asks of the gate to somebody else's party. This one stands for it on a TV, which only
## hosts: it opens nothing. A phone or tablet takes phone_gate.gd, loaded by name, so that a TV reads none of its pages.
extends RefCounted

## A page was added, or what shows changed, and has to be placed.
@warning_ignore("unused_signal")
signal added
## Back to the title.
@warning_ignore("unused_signal")
signal left

const Graphics := preload("res://scripts/graphics.gd")
const ON_A_PHONE := "res://scripts/party/screens/phone_gate.gd"

## The picture choices, set by the shell: the phone's own house takes them.
var graphics: Graphics


## The gate of this device; `shell` is the page it opens over.
static func of(shell: Control, tv: bool, choices: Graphics) -> RefCounted:
	var path := "res://scripts/party/screens/join_gate.gd" if tv else ON_A_PHONE
	var script := load(path) as GDScript
	var gate: RefCounted = script.new() if tv else script.new(shell)
	gate.set("graphics", choices)
	return gate


func open() -> void:
	pass


## One step back. False when nothing is open.
func go_back() -> bool:
	return false


func lay_out(_area: Rect2) -> void:
	pass


## A phone's page or the name page is open.
func is_open() -> bool:
	return false


## The phone's page is up, under the name page or not.
func has_phone() -> bool:
	return false


## The phone's page is what Back and a press would land on.
func phone_in_front() -> bool:
	return false


## The name page; null unless open.
func name_page() -> Control:
	return null


## For the phone's page in front: whether it takes the system's Back by itself.
func swallows_back() -> bool:
	return false


func pass_time(_delta_s: float) -> void:
	pass
