## What a join sends and to which host: the typed code, or the secret of a seat from before. A secret goes only to the
## host that gave it. Nothing here is logged.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const SecretFile := preload("res://scripts/join/secret_file.gd")

var url := ""
var code := ""
## Only ever for the host at url: from its welcome, or from the file when it names that address.
var secret := ""
var file: SecretFile


func point_at(address: String, port: int) -> void:
	var next := "ws://%s:%d" % ["[%s]" % address if address.contains(":") else address, port]
	if next != url:
		secret = ""
	url = next
	if secret == "":
		secret = file.read(url)


## The player typed a code, so a seat from before is not asked for.
func type_code(typed: String) -> void:
	code = typed
	secret = ""


func welcomed(given: String) -> void:
	secret = given
	code = ""
	file.write(url, secret)


## The host does not know the secret.
func forget() -> void:
	secret = ""
	file.forget(url)


## False while there is nothing to send, so the player must be asked for the code.
func has_join() -> bool:
	return secret != "" or code != ""


func join() -> Message:
	return Message.join_with_secret(secret) if secret != "" else Message.join_with_code(code)
