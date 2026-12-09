class_name MainMenu
extends Control

const REFOCUS_ACTIONS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_focus_next", &"ui_accept"]

@export var game_scene: PackedScene
@export var new_game_button: Button


func _ready() -> void:
	new_game_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() != null:
		return
	if REFOCUS_ACTIONS.any(func(action: StringName) -> bool: return event.is_action_pressed(action)):
		new_game_button.grab_focus()
		get_viewport().set_input_as_handled()


func _on_new_game_pressed() -> void:
	get_tree().change_scene_to_packed(game_scene)


func _on_quit_pressed() -> void:
	get_tree().quit()
