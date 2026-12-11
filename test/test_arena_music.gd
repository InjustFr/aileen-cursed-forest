extends GutTest

var a := AudioStreamGenerator.new()
var b := AudioStreamGenerator.new()


func after_each() -> void:
	Audio.play_music(null, 0.0)


func test_defaults() -> void:
	var arena: Arena = add_child_autofree(Arena.new())
	assert_null(arena.combat_music)
	assert_null(arena.ambient_music)
	assert_eq(arena.music_fade, 1.0)


func test_combat_then_ambient_on_clear() -> void:
	var arena := Arena.new()
	arena.combat_music = a
	arena.ambient_music = b
	arena.music_fade = 0.0
	add_child_autofree(arena)
	assert_eq(Audio._active.stream, a)
	var enemy := Enemy.new()
	arena.add_enemy(enemy, Vector2.ZERO)
	enemy.died.emit()
	assert_eq(Audio._active.stream, b)
