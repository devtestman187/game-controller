extends "res://tests/case.gd"
## Planted for test_runner.gd: passes only with --seed=7.


func test_a_party_host_draws_with_seed_7() -> void:
	var page := NetHostPage.new()
	await mount(page, Vector2i(100, 100))
	eq(page.rng.seed, 7, "the host's seed")
