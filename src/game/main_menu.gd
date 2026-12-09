class_name MainMenu
extends Control

@export var game_scene: PackedScene
@export var new_game_button: Button


func _ready() -> void:
	new_game_button.grab_focus()


func _on_new_game_pressed() -> void:
	get_tree().change_scene_to_packed(game_scene)


func _on_quit_pressed() -> void:
	get_tree().quit()
