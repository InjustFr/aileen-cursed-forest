extends GutTest
## Aileen owns a full Health ResourceComponent.


func test_player_health_is_full_after_ready() -> void:
	var player: Player = add_child_autofree((load("res://src/entities/player/player.tscn") as PackedScene).instantiate() as Player)
	assert_not_null(player.health)
	assert_eq(player.health.name, &"Health")
	assert_eq(player.health.current, player.health.max_value)
