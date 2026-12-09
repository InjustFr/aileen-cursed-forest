extends GutTest

const GAME_PATH: String = "res://src/game/game.tscn"


func test_game_instantiates_room_with_run_state() -> void:
	var game: Game = _game()
	if game == null:
		return
	assert_not_null(game.run_state)
	assert_not_null(game.room)
	assert_eq(game.get_child_count(), 1)
	assert_eq(game.get_child(0), game.room)
	assert_same(game.room.run_state, game.run_state)


func test_hud_bound_through_game() -> void:
	var game: Game = _game()
	if game == null:
		return
	assert_eq(game.room.hud.health_bar.resource, game.room.player.health)


func test_null_arena_adds_no_child() -> void:
	var game: Game = add_child_autofree(Game.new())
	assert_eq(game.get_child_count(), 0)
	assert_null(game.room)
	assert_push_error("Game: arena must be a Room scene")


func _game() -> Game:
	if OS.has_environment("AILEEN_NO_ASSETS"):
		pending("Pixel Crawler packs not available")
		return null
	return add_child_autofree((load(GAME_PATH) as PackedScene).instantiate())
