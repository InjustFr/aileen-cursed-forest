class_name Arena
extends Node2D
## Holds an encounter's enemies. Emits cleared once, when every enemy added so far has died (counted from died, never from children).

signal cleared

## Where enemies and projectiles go; the arena itself when unset.
@export var container: Node2D

var _added: int = 0
var _dead: int = 0
var _cleared: bool = false


func _ready() -> void:
	if container == null:
		container = self


## Adds `enemy` under the container at global `at` and counts it toward cleared.
func add_enemy(enemy: Enemy, at: Vector2) -> void:
	_added += 1
	enemy.died.connect(_on_enemy_died, CONNECT_ONE_SHOT)  # a second died does not count twice
	container.add_child(enemy)
	enemy.global_position = at


func _on_enemy_died() -> void:
	_dead += 1
	if _dead == _added and not _cleared:
		_cleared = true
		cleared.emit()
