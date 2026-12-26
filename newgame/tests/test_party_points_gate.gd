## The points pages' opening and closing over the shell, where the shell has no town to give them.
extends "res://tests/join_net_case.gd"

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const PointsGate := preload("res://scripts/party/screens/points_gate.gd")
const RewardPage := preload("res://scripts/party/screens/reward_page.gd")

var _port := 0
var _save := ""


func unmount() -> void:
	super()
	HostPage.default_port = _port
	HostPage.default_save_path = _save


func test_the_moment_closes_without_a_town() -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("party_points_gate.json")
	NetSavedJson.remove(HostPage.default_save_path)
	var host := HostPage.new()
	tree.root.add_child(host)
	check(host.start(), "hosting")
	host.open_party()
	var shell := Control.new()
	tree.root.add_child(shell)
	var gate := PointsGate.new(shell)
	# The moment is up, and the party has gone back to its lobby.
	gate.reward = RewardPage.new()
	shell.add_child(gate.reward)
	await settle()
	gate.follow(host, null)
	check(gate.reward == null, "the moment's page is closed")
	eq(shell.get_child_count(), 0, "and off the screen")
	shell.free()
	host.free()
