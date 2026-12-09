class_name Arena
extends Node2D

signal cleared

@export var container: Node2D
@export var combat_music: AudioStream
@export var ambient_music: AudioStream
@export var music_fade: float = 1.0

var _added: int = 0
var _dead: int = 0
var _cleared: bool = false


func _ready() -> void:
	Audio.play_music(combat_music, music_fade)


func add_enemy(enemy: Enemy, at: Vector2) -> void:
	_added += 1
	enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)  # a second died does not count twice
	var parent: Node2D = container if container else self
	parent.add_child(enemy)
	# global_position needs the tree; off-tree, `at` is local to the parent
	if enemy.is_inside_tree():
		enemy.global_position = at
	else:
		enemy.position = at


func _on_enemy_died() -> void:
	_dead += 1
	if _dead == _added and not _cleared:
		_cleared = true
		Audio.play_music(ambient_music, music_fade)
		cleared.emit()
