## "Play here" over the shell: the hosting of one player on this device. There is no lobby, so setup stands first, comes
## back with a New party, and its Back leads to the title.
extends "res://scripts/party/screens/hosting_gate.gd"

const AloneHost := preload("res://scripts/party/screens/alone_host.gd")


func open(_tv: bool) -> void:
	_open_host(AloneHost.new())
	_open_setup()


## More, then setup or the end page straight to the title.
func go_back() -> bool:
	if more != null:
		_close_more()
		return true
	if setup != null:
		close_setup()
	_close_host()
	return false


func stand_behind(covered: bool, rally: RallyPage) -> void:
	var alone: AloneHost = host
	alone.corner = null if rally == null else rally.corner
	if not covered:
		_open_setup()


func _plays_alone() -> bool:
	return true


func _leave_setup() -> void:
	back_chosen.emit()
