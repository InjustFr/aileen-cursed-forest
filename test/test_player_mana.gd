extends GutTest
## Aileen owns a full Mana ResourceComponent, separate from Health.


func _player() -> Player:
	return add_child_autofree((load("res://src/entities/player/player.tscn") as PackedScene).instantiate() as Player)


func test_player_mana_is_full_after_ready() -> void:
	var player: Player = _player()
	assert_not_null(player.mana)
	assert_eq(player.mana.name, &"Mana")
	assert_eq(player.mana.current, player.mana.max_value)


func test_mana_and_health_are_separate() -> void:
	var player: Player = _player()
	assert_ne(player.mana, player.health)
	player.mana.current = 3
	assert_eq(player.health.current, player.health.max_value)
