## The typed-address part of the Join page. A typed join number is tried at one address per network, and the
## address last joined is kept so that the next try can move on from it. The page passes in the network and the
## port, and wires the form, client and finder given here.
extends RefCounted

const JoinClient := preload("res://scripts/join/join_client.gd")
const JoinForm := preload("res://scripts/join/join_form.gd")
const Finder := preload("res://scripts/join/finder.gd")
const Codec := preload("res://scripts/join/codec.gd")
const SweepAddresses := preload("res://scripts/join/sweep_addresses.gd")

## A join number is the last part of an address, so it has no more digits than this.
const JOIN_NUMBER_DIGITS := 3

## The address last joined.
var last_address := ""
## The addresses a typed number may mean, one per network, while none of them has answered.
var targets := PackedStringArray()
## The page's finder, handed over before each submit: the page may replace it after it is built.
var finder: Finder

var _client: JoinClient
var _form: JoinForm


func _init(client: JoinClient, form: JoinForm) -> void:
	_client = client
	_form = form


## The form's Join or Enter: a typed number goes to one address per network, then the address is joined, or its
## code is sent when this host asked for the code again.
func submit(typed: String, code: String, local: Array, loopback_ok: bool, port: int) -> void:
	var address := typed
	targets.clear()
	var number := join_number_in(typed)
	if number > 0:
		# The finder asks this one first when it searches again.
		finder.join_number = number
		var found := SweepAddresses.join_targets(local, number, loopback_ok)
		if found.is_empty():
			var offline := SweepAddresses.own_addresses(local, loopback_ok).is_empty()
			_form.message.text = "No Wi-Fi." if offline else "Check the number."
			return
		# A host that asks for the code again stays the one asked.
		var asking := _client.state() == JoinClient.State.NEEDS_CODE and found.has(last_address)
		address = last_address if asking else found[0]
		targets = found
	if not address.is_valid_ip_address():
		_form.message.text = "Check the address."
	elif code == "":
		_form.message.text = "Type the 4 numbers."
	elif _client.state() == JoinClient.State.NEEDS_CODE and address == last_address:
		_client.submit_code(code)
	elif _client.start(address, port, code) == OK:
		last_address = address
	else:
		_form.message.text = "Check the address."


## Nobody answered at the address: the next try goes to the typed number on the next network.
func try_the_next_network(port: int) -> void:
	if targets.size() < 2:
		return
	var next := targets[(targets.find(last_address) + 1) % targets.size()]
	if _client.redirect(next, port):
		last_address = next


## The join number the text holds, or 0 when it is not one.
static func join_number_in(text: String) -> int:
	if text.is_empty() or text.length() > JOIN_NUMBER_DIGITS:
		return 0
	for digit: String in text:
		if not Codec.DIGITS.contains(digit):
			return 0
	var number := text.to_int()
	return number if number >= SweepAddresses.FIRST_HOST and number <= SweepAddresses.LAST_HOST else 0
